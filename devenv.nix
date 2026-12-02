{
  pkgs,
  config,
  ...
}:

let
  # Keep the core/libraries inside the repo: $HOME is not writable in
  # some environments and the ESP32 core is several GB.
  arduinoDir = "${config.devenv.root}/.arduino";
in
{
  packages = [
    # arduino-cli builds and uploads the sketch.
    pkgs.arduino-cli

    # The ESP32 platform (3.3.12) shells out to python3 for
    # gen_esp32part.py during the build.
    pkgs.python3
  ];

  env = {
    ARDUINO_DIRECTORIES_DATA = "${arduinoDir}/data";
    ARDUINO_DIRECTORIES_USER = "${arduinoDir}/user";
    ARDUINO_DIRECTORIES_DOWNLOADS = "${arduinoDir}/staging";
    ARDUINO_CONFIG_FILE = "${arduinoDir}/arduino-cli.yaml";
  };

  tasks = {
    "comfortroom:install" = {
      description = "Install the arduino-cli config, ESP32 core, and sketch libraries";
      exec = ''
        mkdir -p "$ARDUINO_DIRECTORIES_DATA" "$ARDUINO_DIRECTORIES_USER"

        # First-run setup: board index, ESP32 core, and the libraries the
        # sketch needs. Each step is skipped when already present, so
        # rerunning this task is cheap.
        if [ ! -f "$ARDUINO_CONFIG_FILE" ]; then
          echo "arduino-cli: initialising config in $ARDUINO_CONFIG_FILE"
          arduino-cli config init >/dev/null
          arduino-cli config add board_manager.additional_urls \
            https://espressif.github.io/arduino-esp32/package_esp32_index.json >/dev/null
        fi

        if ! arduino-cli core list 2>/dev/null | grep -q '^esp32:esp32[[:space:]]\+3\.3\.12'; then
          echo "arduino-cli: installing esp32:esp32@3.3.12 (downloads ~1 GB, one-time)"
          arduino-cli core update-index
          arduino-cli core install esp32:esp32@3.3.12
        fi

        install_lib() {
          local name="$1" version="$2"
          if arduino-cli lib list 2>/dev/null \
            | awk -v name="$name" 'NR > 1 && index($0, name) == 1 { found = 1 } END { exit !found }'; then
            return 0
          fi
          echo "arduino-cli: installing $name@$version"
          arduino-cli lib install "$name@$version"
        }

        install_lib "DHT sensor library" "1.4.7"
        install_lib "ESP32_WiFi_Connect" "1.3.2"
        install_lib "PubSubClient" "2.8.0"
        install_lib "ESP Async WebServer" "3.12.1"
        install_lib "Async TCP" "3.6.1"
      '';
    };

    "comfortroom:compile" = {
      description = "Compile the sketch into build/";
      exec = ''
        arduino-cli compile --fqbn esp32:esp32:esp32 --build-path build .
      '';
    };

    "comfortroom:upload" = {
      description = "Upload the compiled sketch (ARDUINO_UPLOAD_PORT overrides /dev/ttyUSB0)";
      exec = ''
        arduino-cli upload \
          -p "''${ARDUINO_UPLOAD_PORT:-/dev/ttyUSB0}" \
          --fqbn esp32:esp32:esp32 \
          --build-path build .
      '';
    };
  };
}
