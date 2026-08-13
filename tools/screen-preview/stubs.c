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
#include <zmk/display/widgets/output_status.h>
#include <zmk/display/widgets/wpm_status.h>
#include <fonts.h>

struct k_work_q *zmk_display_work_q(void) { return NULL; }

int prospector_set_brightness(uint8_t p) { (void)p; return 0; }
int zmk_ble_prof_select(uint8_t i) { (void)i; return 0; }
int zmk_ble_active_profile_index(void) { return 1; }
int zmk_endpoint_toggle_preferred_transport(void) { return 0; }
enum zmk_transport zmk_endpoint_get_preferred_transport(void) { return ZMK_TRANSPORT_BLE; }
struct zmk_endpoint_instance zmk_endpoint_get_selected(void) {
    /* preferred BLE but actually on USB - the silent-fallback case */
    return (struct zmk_endpoint_instance){ZMK_TRANSPORT_USB};
}
bool zmk_ble_profile_is_open(uint8_t i) { return i >= 2; }      /* 3 and 4 unpaired */
bool zmk_ble_profile_is_connected(uint8_t i) { return i == 1; }

static const char *const layer_names[] = {"Base", "Dvorak", "Steno",
                                          "Right", "Left", "Adjust"};
uint8_t zmk_keymap_highest_layer_active(void) { return 0; }
uint8_t zmk_keymap_layer_index_to_id(uint8_t i) { return i; }
uint8_t zmk_keymap_layer_id_to_index(uint8_t id) { return id; }
size_t zmk_keymap_layer_count(void) { return ARRAY_SIZE(layer_names); }
const char *zmk_keymap_layer_name(uint8_t i) {
    return i < ARRAY_SIZE(layer_names) ? layer_names[i] : NULL;
}

int zmk_widget_output_status_init(struct zmk_widget_output_status *w, lv_obj_t *parent) {
    w->obj = lv_label_create(parent);
    lv_label_set_text(w->obj, LV_SYMBOL_WIFI " 2 " LV_SYMBOL_OK);
    return 0;
}
lv_obj_t *zmk_widget_output_status_obj(struct zmk_widget_output_status *w) { return w->obj; }

uint8_t zmk_wpm_get_state(void) { return 0; }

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

int zmk_widget_link_status_init(struct zmk_widget_link_status *w, lv_obj_t *parent) {
    w->obj = lv_label_create(parent);
    lv_obj_set_style_text_font(w->obj, &FoundryGridnikMedium_20, 0);
    lv_obj_set_style_text_color(w->obj, lv_color_hex(0x606060), 0);
    lv_label_set_text(w->obj, "L -54 R -61  133HZ");
    return 0;
}
lv_obj_t *zmk_widget_link_status_obj(struct zmk_widget_link_status *w) { return w->obj; }
