/* Preview config. Deliberately mirrors the firmware: LV_COLOR_DEPTH 16 and
   NO theme, because ZMK implies LV_CONF_MINIMAL. Enabling a theme here would
   hide exactly the black-on-black class of bug this harness exists to catch. */
#pragma once
#define LV_CONF_SKIP 0
#define LV_COLOR_DEPTH 16
#define LV_USE_STDLIB_MALLOC   LV_STDLIB_CLIB
#define LV_USE_STDLIB_STRING   LV_STDLIB_CLIB
#define LV_USE_STDLIB_SPRINTF  LV_STDLIB_CLIB
#define LV_MEM_SIZE (512 * 1024)

#define LV_USE_LOG 0
#define LV_USE_ASSERT_NULL 0
#define LV_USE_ASSERT_MALLOC 0

#define LV_USE_LABEL 1
#define LV_USE_BAR 1
#define LV_USE_SLIDER 1
#define LV_USE_BUTTON 1
#define LV_USE_ROLLER 1
#define LV_USE_FLEX 1
#define LV_USE_GRID 1
#define LV_USE_IMAGE 1
#define LV_USE_ANIMIMG 0

#define LV_USE_THEME_DEFAULT 0
#define LV_USE_THEME_SIMPLE 0
#define LV_USE_THEME_MONO 0

#define LV_FONT_MONTSERRAT_12 1
#define LV_FONT_MONTSERRAT_14 1
#define LV_FONT_MONTSERRAT_20 1
#define LV_FONT_DEFAULT &lv_font_montserrat_20
#define LV_USE_FONT_PLACEHOLDER 1
