/*
 * Stand-ins for the parts the preview does not compile for real: ZMK's own
 * widgets, and the two module widgets that would drag in Bluetooth and HID
 * headers. Each builds an object of representative size and text so the
 * layout it occupies is honest, even though the data is fixed.
 */
#include <lvgl.h>
#include <zephyr/kernel.h>
#include <zmk/keymap.h>
#include <zmk/ble.h>
#include <zmk/endpoints.h>
#include "widgets/modifier_indicator.h"
#include "widgets/link_status.h"
#include <zmk/display/widgets/wpm_status.h>
#include <fonts.h>

struct k_work_q *zmk_display_work_q(void) { return NULL; }
long long k_uptime_get(void) { return 1000000; }

int prospector_set_brightness(uint8_t p) { (void)p; return 0; }
uint8_t prospector_display_get_brightness(void) { return 80; }
int prospector_display_set_brightness(uint8_t p) { (void)p; return 0; }
int zmk_ble_prof_select(uint8_t i) { (void)i; return 0; }
void zmk_ble_clear_all_bonds(void) {}
int bootmode_set(uint8_t mode) { (void)mode; return 0; }
void sys_reboot(int type) { (void)type; }
int zmk_ble_active_profile_index(void) { return 1; }
int zmk_endpoint_toggle_preferred_transport(void) { return 0; }
enum zmk_transport zmk_endpoint_get_preferred_transport(void) { return ZMK_TRANSPORT_BLE; }
struct zmk_endpoint_instance zmk_endpoint_get_selected(void) {
    /* preferred BLE but actually on USB - the silent-fallback case */
    return (struct zmk_endpoint_instance){ZMK_TRANSPORT_USB};
}
bool zmk_ble_profile_is_open(uint8_t i) { return i >= 2; }      /* 3 and 4 unpaired */
bool zmk_ble_profile_is_connected(uint8_t i) { return i == 1; }
bool zmk_usb_is_hid_ready(void) { return true; }
bool zmk_ble_active_profile_is_connected(void) { return true; }
bool zmk_ble_active_profile_is_open(void) { return false; }

static const char *const layer_names[] = {"Base", "Dvorak", "Steno",
                                          "Right", "Left", "Adjust"};
uint8_t zmk_keymap_highest_layer_active(void) { return 0; }
uint8_t zmk_keymap_layer_index_to_id(uint8_t i) { return i; }
uint8_t zmk_keymap_layer_id_to_index(uint8_t id) { return id; }
size_t zmk_keymap_layer_count(void) { return ARRAY_SIZE(layer_names); }
const char *zmk_keymap_layer_name(uint8_t i) {
    return i < ARRAY_SIZE(layer_names) ? layer_names[i] : NULL;
}

static const uint8_t fake_wpm[] = {
    0,  0,  0,  12, 34, 48, 55, 61, 58, 66, 72, 69, 74, 81, 77, 70, 64, 58, 40, 22,
    9,  0,  0,  0,  0,  0,  0,  15, 38, 52, 47, 63, 78, 92, 104, 112, 108, 96, 101, 114,
    106, 93, 84, 74, 66, 61, 58, 64, 70, 67, 59, 54, 60, 65, 63, 57, 60, 66, 64, 62,
};
static unsigned fake_wpm_pos;
uint8_t zmk_wpm_get_state(void) {
    unsigned i = fake_wpm_pos++ / 2;
    return i < ARRAY_SIZE(fake_wpm) ? fake_wpm[i] : 62;
}

int zmk_widget_modifier_indicator_init(struct zmk_widget_modifier_indicator *w,
                                       lv_obj_t *parent) {
    w->obj = lv_label_create(parent);
    lv_obj_set_style_text_font(w->obj, &Symbols_Semibold_32, 0);
    lv_obj_set_style_text_color(w->obj, lv_color_hex(0xFFFFFF), 0);
    lv_label_set_text(w->obj, "WXYZ");
    return 0;
}
lv_obj_t *zmk_widget_modifier_indicator_obj(struct zmk_widget_modifier_indicator *w) {
    return w->obj;
}

/* Mirrors link_status.c's geometry (three labels, one per battery column plus a
   shared rate in the gap). The real file is not compiled here because it pulls
   in Bluetooth and HCI headers - keep this in step if that layout changes. */
int zmk_widget_link_status_init(struct zmk_widget_link_status *w, lv_obj_t *parent) {
    w->obj = lv_obj_create(parent);
    lv_obj_remove_style_all(w->obj);
    lv_obj_set_size(w->obj, lv_pct(100), 22);

    lv_obj_t *left = lv_label_create(w->obj);
    lv_obj_set_style_text_font(left, &FoundryGridnikMedium_20, 0);
    lv_obj_set_style_text_color(left, lv_color_hex(0x707070), 0);
    lv_label_set_text(left, "-54");
    lv_obj_set_width(left, 118);
    lv_obj_set_style_text_align(left, LV_TEXT_ALIGN_CENTER, 0);
    lv_obj_align(left, LV_ALIGN_LEFT_MID, 16, 0);

    lv_obj_t *right = lv_label_create(w->obj);
    lv_obj_set_style_text_font(right, &FoundryGridnikMedium_20, 0);
    lv_obj_set_style_text_color(right, lv_color_hex(0x707070), 0);
    lv_label_set_text(right, "-61");
    lv_obj_set_width(right, 118);
    lv_obj_set_style_text_align(right, LV_TEXT_ALIGN_CENTER, 0);
    lv_obj_align(right, LV_ALIGN_RIGHT_MID, -16, 0);

    lv_obj_t *rate = lv_label_create(w->obj);
    lv_obj_set_style_text_font(rate, &FoundryGridnikMedium_20, 0);
    lv_obj_set_style_text_color(rate, lv_color_hex(0x505050), 0);
    lv_label_set_text(rate, "133HZ");
    lv_obj_align(rate, LV_ALIGN_CENTER, 0, 0);

    return 0;
}
lv_obj_t *zmk_widget_link_status_obj(struct zmk_widget_link_status *w) { return w->obj; }
