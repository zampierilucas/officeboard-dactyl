/* Force-included. Supplies the Kconfig symbols and the IS_ENABLED() machinery
   the firmware gets from autoconf.h. IS_ENABLED has to evaluate correctly for
   macros that are simply not defined, so this is Zephyr's own construction
   rather than a naive (x). */
#pragma once
#include <stdbool.h>

#define IS_ENABLED(config_macro) Z_IS_ENABLED1(config_macro)
#define Z_IS_ENABLED1(config_macro) Z_IS_ENABLED2(_XXXX##config_macro)
#define _XXXX1 _YYYY,
#define Z_IS_ENABLED2(one_or_two_args) Z_IS_ENABLED3(one_or_two_args true, false)
#define Z_IS_ENABLED3(ignore_this, val, ...) val

/* Mirror the prospector dongle build. */
#define CONFIG_ZMK_KEYBOARD_NAME "Dactyl 5x6"
#define CONFIG_ZMK_WIDGET_OUTPUT_STATUS 1
#define CONFIG_ZMK_WIDGET_WPM_STATUS 1
#define CONFIG_ZMK_SPLIT_BLE_CENTRAL_PERIPHERALS 2
#define CONFIG_ZMK_LOG_LEVEL 0
#define CONFIG_PROSPECTOR_FIXED_BRIGHTNESS 80
