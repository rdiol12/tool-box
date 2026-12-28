// fishhook — rebind symbols in Mach-O images at runtime.
// Based on Facebook's fishhook (BSD-3-Clause). Reimplemented.
//
// How it works:
// Mach-O binaries use lazy/non-lazy symbol pointers in __DATA/__DATA_CONST.
// These pointers are set up by dyld and point to the real function addresses.
// By walking the symbol table and finding the indirect symbol entries that
// correspond to __la_symbol_ptr and __nl_symbol_ptr sections, we can replace
// the pointer values with our own function addresses.

#include "fishhook.h"

#include <dlfcn.h>
#include <mach-o/dyld.h>
#include <mach-o/loader.h>
#include <mach-o/nlist.h>
#include <stdlib.h>
#include <string.h>

#ifdef __LP64__
typedef struct mach_header_64 mach_header_t;
typedef struct segment_command_64 segment_command_t;
typedef struct section_64 section_t;
typedef struct nlist_64 nlist_t;
#define LC_SEGMENT_ARCH LC_SEGMENT_64
#else
typedef struct mach_header mach_header_t;
typedef struct segment_command segment_command_t;
typedef struct section section_t;
typedef struct nlist nlist_t;
#define LC_SEGMENT_ARCH LC_SEGMENT
#endif

struct rebindings_entry {
    struct rebinding *rebindings;
    size_t rebindings_nel;
    struct rebindings_entry *next;
};

static struct rebindings_entry *_rebindings_head = NULL;

static int prepend_rebindings(struct rebindings_entry **head,
                              struct rebinding rebindings[],
                              size_t nel) {
    struct rebindings_entry *new_entry = malloc(sizeof(struct rebindings_entry));
    if (!new_entry) return -1;
    new_entry->rebindings = malloc(sizeof(struct rebinding) * nel);
    if (!new_entry->rebindings) { free(new_entry); return -1; }
    memcpy(new_entry->rebindings, rebindings, sizeof(struct rebinding) * nel);
    new_entry->rebindings_nel = nel;
    new_entry->next = *head;
    *head = new_entry;
    return 0;
}

static void perform_rebinding_with_section(struct rebindings_entry *rebindings,
                                           section_t *section,
                                           intptr_t slide,
                                           nlist_t *symtab,
                                           char *strtab,
                                           uint32_t *indirect_symtab) {
    uint32_t *indirect = indirect_symtab + section->reserved1;
    void **indirect_ptr = (void **)(section->addr + slide);

    for (uint32_t i = 0; i < section->size / sizeof(void *); i++) {
        uint32_t symtab_index = indirect[i];
        if (symtab_index == 0x80000000 || // INDIRECT_SYMBOL_ABS
            symtab_index == (0x80000000 | 0x40000000)) // INDIRECT_SYMBOL_LOCAL
            continue;

        uint32_t strtab_offset = symtab[symtab_index].n_un.n_strx;
        char *symbol_name = strtab + strtab_offset;
        // Skip the leading underscore
        if (strtab_offset == 0) continue;
        bool symbol_name_longer_than_1 = symbol_name[0] && symbol_name[1];

        struct rebindings_entry *cur = rebindings;
        while (cur) {
            for (size_t j = 0; j < cur->rebindings_nel; j++) {
                // Compare without leading underscore
                const char *target = cur->rebindings[j].name;
                const char *sym = symbol_name_longer_than_1 && symbol_name[0] == '_'
                                  ? symbol_name + 1 : symbol_name;
                if (strcmp(sym, target) == 0) {
                    if (cur->rebindings[j].replaced != NULL &&
                        indirect_ptr[i] != cur->rebindings[j].replacement) {
                        *(cur->rebindings[j].replaced) = indirect_ptr[i];
                    }
                    indirect_ptr[i] = cur->rebindings[j].replacement;
                    goto next_symbol;
                }
            }
            cur = cur->next;
        }
    next_symbol:;
    }
}

static void rebind_symbols_for_image(struct rebindings_entry *rebindings,
                                     const mach_header_t *header,
                                     intptr_t slide) {
    Dl_info info;
    if (dladdr(header, &info) == 0) return;

    segment_command_t *linkedit_seg = NULL;
    struct symtab_command *symtab_cmd = NULL;
    struct dysymtab_command *dysymtab_cmd = NULL;

    uintptr_t cur = (uintptr_t)header + sizeof(mach_header_t);
    for (uint32_t i = 0; i < header->ncmds; i++) {
        struct load_command *lc = (struct load_command *)cur;
        if (lc->cmd == LC_SEGMENT_ARCH) {
            segment_command_t *seg = (segment_command_t *)cur;
            if (strcmp(seg->segname, SEG_LINKEDIT) == 0) {
                linkedit_seg = seg;
            }
        } else if (lc->cmd == LC_SYMTAB) {
            symtab_cmd = (struct symtab_command *)cur;
        } else if (lc->cmd == LC_DYSYMTAB) {
            dysymtab_cmd = (struct dysymtab_command *)cur;
        }
        cur += lc->cmdsize;
    }

    if (!linkedit_seg || !symtab_cmd || !dysymtab_cmd) return;

    uintptr_t linkedit_base = (uintptr_t)slide + linkedit_seg->vmaddr - linkedit_seg->fileoff;
    nlist_t *symtab = (nlist_t *)(linkedit_base + symtab_cmd->symoff);
    char *strtab = (char *)(linkedit_base + symtab_cmd->stroff);
    uint32_t *indirect_symtab = (uint32_t *)(linkedit_base + dysymtab_cmd->indirectsymoff);

    cur = (uintptr_t)header + sizeof(mach_header_t);
    for (uint32_t i = 0; i < header->ncmds; i++) {
        struct load_command *lc = (struct load_command *)cur;
        if (lc->cmd == LC_SEGMENT_ARCH) {
            segment_command_t *seg = (segment_command_t *)cur;
            if (strcmp(seg->segname, SEG_DATA) != 0 &&
                strcmp(seg->segname, "__DATA_CONST") != 0) {
                cur += lc->cmdsize;
                continue;
            }
            section_t *sect = (section_t *)(cur + sizeof(segment_command_t));
            for (uint32_t j = 0; j < seg->nsects; j++) {
                uint8_t type = sect[j].flags & SECTION_TYPE;
                if (type == S_LAZY_SYMBOL_POINTERS || type == S_NON_LAZY_SYMBOL_POINTERS) {
                    perform_rebinding_with_section(rebindings, &sect[j], slide,
                                                  symtab, strtab, indirect_symtab);
                }
            }
        }
        cur += lc->cmdsize;
    }
}

static void _rebind_symbols_for_image(const struct mach_header *header, intptr_t slide) {
    rebind_symbols_for_image(_rebindings_head, (const mach_header_t *)header, slide);
}

int rebind_symbols(struct rebinding rebindings[], size_t rebindings_nel) {
    int retval = prepend_rebindings(&_rebindings_head, rebindings, rebindings_nel);
    if (retval < 0) return retval;

    // If this is the first call, register for future image loads
    if (_rebindings_head->next == NULL) {
        _dyld_register_func_for_add_image(_rebind_symbols_for_image);
    } else {
        // Rebind in all currently loaded images
        uint32_t c = _dyld_image_count();
        for (uint32_t i = 0; i < c; i++) {
            rebind_symbols_for_image(_rebindings_head,
                                    (const mach_header_t *)_dyld_get_image_header(i),
                                    _dyld_get_image_vmaddr_slide(i));
        }
    }
    return 0;
}

int rebind_symbols_image(void *header, intptr_t slide,
                         struct rebinding rebindings[], size_t rebindings_nel) {
    struct rebindings_entry *entry = NULL;
    int retval = prepend_rebindings(&entry, rebindings, rebindings_nel);
    if (retval < 0) return retval;
    rebind_symbols_for_image(entry, (const mach_header_t *)header, slide);
    // Clean up
    if (entry) { free(entry->rebindings); free(entry); }
    return 0;
}
