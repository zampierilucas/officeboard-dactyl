/* Renders the real zmk_display_status_screen() into a PNG. */
#include <lvgl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <stdbool.h>
#include <stdlib.h>

#define W 280
#define H 240

extern lv_obj_t *zmk_display_status_screen(void);
extern lv_obj_t *prospector_settings_screen(lv_event_cb_t cb);
extern lv_obj_t *prospector_maintenance_screen(lv_event_cb_t cb);

/* Mirrors of battery_bar.c's file-local state structs, so the preview can push
   representative values through the real update paths. Keep in step with that
   file if the structs change. */
struct battery_update_state { uint8_t source; uint8_t level; };
struct connection_update_state { uint8_t source; bool connected; };
extern void battery_bar_battery_update_cb(struct battery_update_state state);
extern void battery_bar_connection_update_cb(struct connection_update_state state);
struct wpm_status_state { uint8_t wpm; };
struct endpoint_status_state {
    int selected; uint8_t profile_index;
    bool profile_connected; bool profile_bonded; bool usb_ready;
};
extern void endpoint_status_update_cb(struct endpoint_status_state state);
struct layer_roller_state { uint8_t index; };
extern void layer_roller_update_cb(struct layer_roller_state state);
extern void wpm_status_update_cb(struct wpm_status_state state);

static uint8_t rgb[W * H * 3];

/* Fake clock advanced by hand, so fades and bar animations finish
   deterministically rather than depending on loop speed. */
static uint32_t fake_ms;
static uint32_t tick_get(void) { return fake_ms; }

static void flush_cb(lv_display_t *disp, const lv_area_t *area, uint8_t *px_map) {
    uint16_t *src = (uint16_t *)px_map;
    for (int y = area->y1; y <= area->y2; y++) {
        for (int x = area->x1; x <= area->x2; x++) {
            uint16_t c = *src++;
            uint8_t *d = &rgb[(y * W + x) * 3];
            d[0] = (uint8_t)(((c >> 11) & 0x1F) * 255 / 31);
            d[1] = (uint8_t)(((c >> 5) & 0x3F) * 255 / 63);
            d[2] = (uint8_t)((c & 0x1F) * 255 / 31);
        }
    }
    lv_display_flush_ready(disp);
}

int main(int argc, char **argv) {
    static uint8_t buf[W * H * 2];

    lv_init();
    lv_tick_set_cb(tick_get);

    lv_display_t *disp = lv_display_create(W, H);
    lv_display_set_flush_cb(disp, flush_cb);
    lv_display_set_buffers(disp, buf, NULL, sizeof(buf), LV_DISPLAY_RENDER_MODE_FULL);

    lv_obj_t *status = zmk_display_status_screen();
    const char *which = getenv("PREVIEW_SCREEN");
    lv_obj_t *target = status;
    if (which && !strcmp(which, "settings")) {
        target = prospector_settings_screen(NULL);
    } else if (which && (!strcmp(which, "reset") || !strcmp(which, "confirm"))) {
        target = prospector_maintenance_screen(NULL);
    }
    lv_screen_load(target);

    if (which && !strcmp(which, "confirm")) {
        /* children: title, hint, unpair button, bootloader button */
        lv_obj_send_event(lv_obj_get_child(target, 2), LV_EVENT_CLICKED, NULL);
    }

    battery_bar_connection_update_cb((struct connection_update_state){0, true});
    battery_bar_connection_update_cb((struct connection_update_state){1, true});
    battery_bar_battery_update_cb((struct battery_update_state){0, 87});
    battery_bar_battery_update_cb((struct battery_update_state){1, 36});

    /* The first keypress fires a WPM event - this is where the widget was
       observed jumping to the bottom-right corner. */
    wpm_status_update_cb((struct wpm_status_state){62});
    /* selected = ZMK_TRANSPORT_USB(1), profile 2, bonded and connected */
    endpoint_status_update_cb((struct endpoint_status_state){1, 1, true, true, true});
    /* layer 2 = Steno, one of the two the user reports as not showing */
    layer_roller_update_cb((struct layer_roller_state){0});

    for (int i = 0; i < 80; i++) {
        fake_ms += 30;
        lv_timer_handler();
    }

    for (int i = 0; i < 120; i++) {
        fake_ms += 1000;
        lv_timer_handler();
    }

    const char *out = argc > 1 ? argv[1] : "screen.ppm";
    FILE *f = fopen(out, "wb");
    if (!f) { perror("open"); return 1; }
    fprintf(f, "P6\n%d %d\n255\n", W, H);
    fwrite(rgb, 1, sizeof(rgb), f);
    fclose(f);
    printf("wrote %s (%dx%d)\n", out, W, H);
    return 0;
}
