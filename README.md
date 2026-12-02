# ComfortRoom

ESP32/Arduino firmware: DHT11 temperature/humidity, LDR, PIR, and buzzer,
reporting over MQTT.

## Prerequisites

- An ESP32 board, USB cable, and (usually) membership in the `dialout` group
  for `/dev/ttyUSB0` / `/dev/ttyACM0`.
- [Nix](https://nixos.org) with flakes enabled (`experimental-features =
  "nix-command flakes"`).
- [devenv](https://devenv.sh/getting-started/). The environment provides
  `arduino-cli` and `python3` from nixpkgs.
- Optional: [direnv](https://direnv.net) with the `use devenv` hook to
  activate the environment automatically; otherwise run `devenv shell`.
- The ESP32 core and libraries are installed on demand by the
  `comfortroom:install` task into `.arduino/` (gitignored); the first run
  downloads roughly 1 GB.

<details>
<summary>Without Nix</summary>

Install `arduino-cli`, then:

```sh
arduino-cli config add board_manager.additional_urls \
  https://espressif.github.io/arduino-esp32/package_esp32_index.json
arduino-cli core update-index
arduino-cli core install esp32:esp32@3.3.12
arduino-cli lib install "DHT sensor library@1.4.7" "ESP32_WiFi_Connect@1.3.2" \
  "PubSubClient@2.8.0" "ESP Async WebServer@3.12.1" "Async TCP@3.6.1"
```

</details>

## Install the toolchain

Once per checkout (skipped steps are cheap on later runs):

```sh
devenv tasks run comfortroom:install
```

This installs `esp32:esp32@3.3.12` and the required libraries into
`.arduino/` (gitignored). Tasks are not run automatically when the shell
starts.

## Compile

Tasks run from the project root (the directory name must match
`ComfortRoom.ino`):

```sh
devenv tasks run comfortroom:compile
```

This runs `arduino-cli compile --fqbn esp32:esp32:esp32 --build-path build .`
from the project root. The images are written to `build/` (e.g.
`ComfortRoom.ino.bin`). Delete `build/` for a clean rebuild.

## Upload

With the board connected, find the port:

```sh
devenv shell -- arduino-cli board list
```

Then upload (defaults to `/dev/ttyUSB0`):

```sh
devenv tasks run comfortroom:upload
```

Override the port with `ARDUINO_UPLOAD_PORT`:

```sh
ARDUINO_UPLOAD_PORT=/dev/ttyACM0 devenv tasks run comfortroom:upload
```
