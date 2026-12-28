// KRWBridge.h — Objective-C bridging header for lara-f2 C APIs
#ifndef KRWBridge_h
#define KRWBridge_h

#import <stdint.h>
#import <stdbool.h>
#import <stddef.h>

// ---- Exploit lifecycle ----
extern int control_socket;
extern int rw_socket;
extern uint64_t kernel_base;
extern uint64_t kernel_slide;

typedef void (*ds_log_callback_t)(const char *message);
typedef void (*ds_progress_callback_t)(double progress);
typedef void (*ds_status_callback_t)(const char *status);

void ds_set_log_callback(ds_log_callback_t callback);
void ds_set_progress_callback(ds_progress_callback_t callback);
void ds_set_status_callback(ds_status_callback_t callback);
int ds_run(void);
void ds_request_cancel(void);
void ds_fini(void);
bool ds_is_ready(void);

// ---- Kernel R/W ----
uint64_t ds_kread64(uint64_t address);
bool ds_kread64_checked(uint64_t address, uint64_t *out);
uint32_t ds_kread32(uint64_t address);
uint16_t ds_kread16(uint64_t addr);
uint8_t ds_kread8(uint64_t addr);
void ds_kwrite64(uint64_t address, uint64_t value);
bool ds_kwrite64_checked(uint64_t address, uint64_t value);
bool ds_kwrite64_exact(uint64_t address, uint64_t value);
void ds_kwrite32_exact(uint64_t address, uint32_t value);
void ds_kwrite32(uint64_t address, uint32_t value);
void ds_kwrite16(uint64_t addr, uint16_t val);

// ---- Helpers ----
bool ds_isvalid(uint64_t addr);
bool ds_is_mapped(uint64_t address);
bool ds_supports_kcall(void);
bool ds_carrier_active(void);
int ds_hw_mte_enabled(void);
int ds_mte_carrier_only(void);
int ds_mte_degraded_mode(void);
int ds_terminus_runtime_ready(void);
void ds_suspend_carrier(void);
int ds_resume_carrier(void);
void ds_clear_carrier_suspension(void);
int ds_krw_load_count(void);

// ---- Post-exploit ----
int ds_sbx_escape(void);
int ds_vfs_init(void);
int ds_initialize_system(void);
void lara_flush_cfprefsd(void);
void lara_flush_font_caches(void);

// ---- RemoteCall ----
int ds_remotecall_init(void);
void ds_remotecall_fini(void);

// ---- VFS/Namecache ----
int ds_test_vfs_listdir(const char *path);
void ds_vfs_probe(void);

#endif /* KRWBridge_h */
