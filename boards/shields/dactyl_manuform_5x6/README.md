# Dactyl Manuform 5x6 ZMK Configuration

## Hardware

- **Board**: nice!nano v2 (nRF52840)
- **Architecture**: 3-device wireless split (left peripheral + right peripheral + USB dongle central)
- **Alternative**: Dongle-less BLE mode (left as central, direct host connection)

## Keymap

6 layers with tri-layer conditional activation. Bootloader access via 3-key combos (C+V+B or N+M+COMMA on Right/Left layers). BT clear requires 5 taps on the Z position while holding the Left layer. Dvorak toggle available on the Adjust layer.

### Layer 0: Base (QWERTY)

```
 ,------------------------------------------.                    ,------------------------------------------.
 |  ESC |   1  |   2  |   3  |   4  |   5  |                    |   6  |   7  |   8  |   9  |   0  | BSPC |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |  TAB |   Q  |   W  |   E  |   R  |   T  |                    |   Y  |   U  |   I  |   O  |   P  |   -  |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 | SHFT |   A  |   S  |   D  |   F  |   G  |                    |   H  |   J  |   K  |   L  |   ;  |   '  |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 | CTRL |   Z  |   X  |   C  |   V  |   B  |                    |   N  |   M  |   ,  |   .  |   /  |   \  |
 `------+------+------+------+------+------'                    `------+------+------+------+------+------'
                       |   [  |   ]  |                                         |   +  |   =  |
                       `------+------+------.                    ,------+------+------'
                                     | LEFT | SPC  |            | ENTR |RIGHT |
                                     |------+------|            |------+------|
                                     | LGUI | DEL  |            | PGUP | PGDN |
                                     |------+------|            |------+------|
                                     | LALT | BSPC |            | HOME | END  |
                                     `-------------'            `-------------'
```

- **LEFT** = `mo 4` (Left layer)
- **RIGHT** = `mo 3` (Right layer)

### Layer 1: Dvorak (toggled from Adjust layer)

Replaces only the alpha keys. All modifiers, number row, and thumb cluster inherit from Base.

```
 ,------------------------------------------.                    ,------------------------------------------.
 |      |      |      |      |      |      |                    |      |      |      |      |      |      |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |   '  |   ,  |   .  |   P  |   Y  |                    |   F  |   G  |   C  |   R  |   L  |   /  |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |   A  |   O  |   E  |   U  |   I  |                    |   D  |   H  |   T  |   N  |   S  |   -  |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |   ;  |   Q  |   J  |   K  |   X  |                    |   B  |   M  |   W  |   V  |   Z  |      |
 `------+------+------+------+------+------'                    `------+------+------+------+------+------'
 Thumb cluster: all transparent (inherits from Base)
```

- Empty cells are transparent (inherit from Base)
- Toggle on/off from the Adjust layer (DVORK key)
- `&to 0` on Adjust resets back to QWERTY

### Layer 2: Steno (toggled from Adjust layer)

Plover QWERTY protocol. Each key sends the QWERTY keycode Plover expects. Vowels on thumb cluster. Requires [Plover](https://www.openstenoproject.org/plover/) running on the host.

```
 ,------------------------------------------.                    ,------------------------------------------.
 |  #1  |  #2  |  #3  |  #4  |  #5  |  #6  |                    |  #7  |  #8  |  #9  |  #0  |      |      |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |  S   |  T   |  P   |  H   |  *   |                    |  *   |  F   |  P   |  L   |  T   |  D   |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |  S   |  K   |  W   |  R   |  *   |                    |  *   |  R   |  B   |  G   |  S   |  Z   |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |      |      |      |      |      |                    |      |      |      |      |      |      |
 `------+------+------+------+------+------'                    `------+------+------+------+------+------'
                       |      |      |                                         |      |      |
                       `------+------+------.                    ,------+------+------'
                                     |  A   |  O   |            |  E   |  U   |
                                     |------+------|            |------+------|
                                     |      |      |            |      |      |
                                     |------+------|            |------+------|
                                     |      | EXIT |            | EXIT |      |
                                     `-------------'            `-------------'
```

- **#1-#0** = Number bar (hold with steno keys for numbers)
- **EXIT** = `tog 2` (toggles steno off)
- Steno labels show steno key names; actual keycodes are the Plover QWERTY mapping
- Set Plover machine type to "Keyboard" on the host

### Layer 3: Right (held with right thumb)

```
 ,------------------------------------------.                    ,------------------------------------------.
 |   `  |      |      |      |      |      |                    | F20  | F21  |      |      |      | DEL  |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |      |      |      |      |      |                    |      |      |  UP  |      |      |   +  |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |      |      |      |      |      |                    |      | LEFT | DOWN |RIGHT |   -  |   '  |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |      |      |      |      |      |                    | BOOT |      |      |      |   =  |   _  |
 `------+------+------+------+------+------'                    `------+------+------+------+------+------'
                       |      |  c   |                                         |      |      |
                       `------+------+------.                    ,------+------+------'
                                     |      |      |            |      | #### |
                                     `------+------'            `------+------'
```

- **c** = `RA(COMMA)` (cedilla)
- **BOOT** = bootloader (also accessible via C+V+B combo)
- **####** = layer held active
- Empty cells are transparent (inherit from Base)

### Layer 4: Left (held with left thumb)

```
 ,------------------------------------------.                    ,------------------------------------------.
 |   `  |  F1  |  F2  |  F3  |  F4  |  F5  |                    |  F6  |  F7  |  F8  |  F9  | F10  | F11  |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |      |      |  UP  |      |      |                    |      |      |      |      | F12  |VOL UP|
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |      | LEFT | DOWN |RIGHT |      |                    |      | PREV | PLAY | NEXT |      |VOL DN|
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |BT5x*|      |PSCRN |      | BOOT |                    | BOOT |      |      |      |  n   |      |
 `------+------+------+------+------+------'                    `------+------+------+------+------+------'
                       |   {  |   }  |                                         |   `  |   ~  |
                       `------+------+------.                    ,------+------+------'
                                     | #### |      |            |      |      |
                                     |------+------|            |------+------|
                                     |      |      |            |      |      |
                                     |------+------|            |------+------|
                                     |      | MUTE |            | MUTE |      |
                                     `-------------'            `-------------'
```

- **BT5x** = BT Clear All (tap Z position 5 times quickly)
- **n** = `RA(COMMA)` (tilde n)
- **####** = layer held active

### Layer 5: Adjust (tri-layer: Left + Right held simultaneously)

```
 ,------------------------------------------.                    ,------------------------------------------.
 |BTCLR | BT 1 | BT 2 | BT 3 | BT 4 | BT 5 |                    |DVORK |STENO |      |      |      | QWRT |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |      |      |      |      |BTNXT |                    |      |      |      |      |      |      |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |OUTTOG|      |      |      |      |BTPRV |                    |      |      |      |      |      |      |
 |------+------+------+------+------+------|                    |------+------+------+------+------+------|
 |      |      |      |      |      |      |                    |      |      |      |      |      |      |
 `------+------+------+------+------+------'                    `------+------+------+------+------+------'
```

- **BTCLR** = Clear current BT profile
- **BT 1-5** = Select BT profile
- **BTNXT/BTPRV** = Next/previous BT profile
- **OUTTOG** = Toggle USB/BLE output
- **DVORK** = `tog 1` (toggle Dvorak on/off)
- **STENO** = `tog 2` (toggle Steno on/off)
- **QWRT** = `to 0` (reset to QWERTY, deactivates all toggles)

## Combos

| Combo | Keys | Layers | Action |
|-------|------|--------|--------|
| Bootloader (left) | C + V + B | Right, Left | Enter bootloader |
| Bootloader (right) | N + M + COMMA | Right, Left | Enter bootloader |

## Build Modes

### Dongle mode (default)

3-device wireless: both halves are BLE peripherals, dongle is central + USB.

| Target | Shield | Artifact |
|--------|--------|----------|
| Left half | `dactyl_manuform_5x6_left` | `dactyl_manuform_5x6_left.uf2` |
| Right half | `dactyl_manuform_5x6_right` | `dactyl_manuform_5x6_right.uf2` |
| Dongle | `dactyl_manuform_5x6_dongle` | `dactyl_manuform_5x6_dongle_studio.uf2` |

### Dongle-less BLE mode

Direct Bluetooth to host. Left half acts as central.

| Target | Shield | Artifact |
|--------|--------|----------|
| Left half (central) | `dactyl_manuform_5x6_left_central` | `dactyl_manuform_5x6_left_central_ble.uf2` |
| Right half (peripheral) | `dactyl_manuform_5x6_right_peripheral` | `dactyl_manuform_5x6_right_peripheral_ble.uf2` |

## Building

```bash
# Build all targets (parallel, incremental)
./build-local.sh

# Clean build
PRISTINE=true ./build-local.sh

# Sequential builds
PARALLEL=false ./build-local.sh

# With USB logging on dongle
BUILD_DONGLE_LOGGING=true ./build-local.sh

# Local ZMK development
USE_LOCAL_ZMK=true ./build-local.sh
```

## Flashing

```bash
# Flash individual targets
./flash.sh left
./flash.sh right
./flash.sh dongle

# BLE mode
./flash.sh left-ble
./flash.sh right-ble

# Reset BT bonds (flash to ALL devices)
./flash.sh reset
```

Flash order: dongle first, then left, then right.
