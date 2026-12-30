{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  fetchurl,
  makeWrapper,
  patchelf,
  pkg-config,
  onnxruntime,
  libopus,
  dbus,
  ffmpeg-headless,
  fontconfig,
  pipewire,
  libGL,
  libxkbcommon,
  wayland,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  libxcb,
}:
let
  onnxModel =
    name: hash:
    fetchurl {
      url = "https://huggingface.co/Ceva-IP/DPDFNet/resolve/dd6818d00f50c836fed43a6243ebe49116de5964/onnx/${name}.onnx";
      inherit hash;
    };
  nativeWeights =
    name: hash:
    fetchurl {
      urls = [
        "https://raw.githubusercontent.com/ceva-ip/DPDFNet/6a5dbd3ea5dbea88c30a2be8e7c689b5eb26b533/native_inference/artifacts/v1/${name}/weights.f32"
        "https://github.com/Fovty/hushmic/releases/download/v0.10.0/${name}.weights.f32"
      ];
      inherit hash;
    };
  model8 = onnxModel "dpdfnet8_48khz_hr" "sha256-ezr7smCgj+mvPRbjvamSlxvh5+lR0d7nwtI19cQ/VjE=";
  model2 = onnxModel "dpdfnet2_48khz_hr" "sha256-fwV1pc7Auk/9j4vWV+BtAH5MzdlV12+quSK50ykdwUs=";
  weights8 = nativeWeights "dpdfnet8_48khz_hr" "sha256-Wlu2eoYZCQxU3CeTU2/oE/44EjsjbURfNDOq/jB1Up0=";
  weights2 = nativeWeights "dpdfnet2_48khz_hr" "sha256-y3JIuPzL/3sy8lTsLtAGHmBFFLLM2Y2ZfNCBqHZCTns=";
  guiLibs = [
    libGL
    libxkbcommon
    wayland
    libx11
    libxcursor
    libxi
    libxrandr
    libxcb
  ];
in
rustPlatform.buildRustPackage rec {
  pname = "hushmic";
  version = "1.1.1";
  src = fetchFromGitHub {
    owner = "Fovty";
    repo = "hushmic";
    tag = "v${version}";
    hash = "sha256-WyFqbM2iYL01e4TIMhCvO9U9jt2BbYBnOuxkfTvBRcg=";
  };
  cargoHash = "sha256-uI9oaKpouSXP5fq6OVg2V6x4x+k1BF+jt1vfSSfQyRI=";
  postPatch = lib.optionalString stdenv.hostPlatform.isAarch64 ''
    substituteInPlace crates/hushmic/src/files/engine.rs \
      --replace-fail 'assert!(e.contains("dpdfnet2_48khz_hr.weights.f32"), "{e}");' \
                     'assert!(e.contains("native engine not built for this platform"), "{e}");'
  '';
  nativeBuildInputs = [
    makeWrapper
    patchelf
    pkg-config
  ];
  buildInputs = [
    onnxruntime
    libopus
  ]
  ++ guiLibs;
  buildFeatures = [ "hushmic/opus" ];
  cargoTestFlags = [
    "--lib"
    "--bins"
  ];
  checkFlags = [
    "--skip=files::cli::tests::options_parse_and_usage_errors_say_why"
    "--skip=selfexe::tests::a_replaced_binary_still_starts_through_proc_self_exe"
    "--skip=files::cli::tests::clean_one_checks_the_space_once_the_file_is_open"
    "--skip=files::gather::tests::a_folder_gives_its_recordings"
    "--skip=files::player::tests::the_restart_players_stretches_meet_with_a_fade"
    "--skip=rt::tests::timeshare_data_loop_in_this_process_never_requests_a_policy_change"
  ];
  HUSHMIC_BUILD_MODEL = "${placeholder "out"}/share/hushmic/models/dpdfnet8_48khz_hr.onnx";
  HUSHMIC_BUILD_DYLIB = "${onnxruntime}/lib/libonnxruntime.so";
  preCheck = ''
    mkdir -p "$out/share/hushmic/models"
    ln -s ${model8} "$out/share/hushmic/models/dpdfnet8_48khz_hr.onnx"
  '';
  postInstall = ''
    install -Dm644 "$(find target -path '*/release/libdpdfnet_ladspa.so' -print -quit)" \
      "$out/lib/ladspa/libdpdfnet_ladspa.so"
    rm -f "$out/lib/libdpdfnet_ladspa.so"
    rm -f "$out/share/hushmic/models/dpdfnet8_48khz_hr.onnx"
    install -Dm644 ${model8} "$out/share/hushmic/models/dpdfnet8_48khz_hr.onnx"
    install -Dm644 ${model2} "$out/share/hushmic/models/dpdfnet2_48khz_hr.onnx"
    install -Dm644 ${weights8} "$out/share/hushmic/models/dpdfnet8_48khz_hr.weights.f32"
    install -Dm644 ${weights2} "$out/share/hushmic/models/dpdfnet2_48khz_hr.weights.f32"
    install -Dm644 packaging/hushmic.desktop "$out/share/applications/hushmic.desktop"
    install -Dm644 packaging/hushmic-clean.desktop "$out/share/applications/hushmic-clean.desktop"
    for icon in packaging/tray/hicolor/*/apps/hushmic.*; do
      install -Dm644 "$icon" "$out/share/icons/hicolor/''${icon#packaging/tray/hicolor/}"
    done
    for size in 16x16 22x22 24x24 32x32 48x48 64x64 128x128 256x256; do
      for icon in hushmic-tray hushmic-tray-off hushmic-tray-bypass hushmic-tray-mute hushmic-tray-error; do
        install -Dm644 "packaging/tray/hicolor/$size/status/$icon.png" \
          "$out/share/icons/hicolor/$size/status/$icon.png"
      done
    done
    for dir in 16x16 16x16@2 22x22 22x22@2 24x24 24x24@2 scalable; do
      for icon in packaging/tray/hicolor/$dir/status/hushmic-mono-*-symbolic.svg \
                  packaging/tray/hicolor/$dir/status/hushmic-mono-symbolic.svg; do
        install -Dm644 "$icon" "$out/share/icons/hicolor/$dir/status/$(basename "$icon")"
      done
    done
    wrapProgram "$out/bin/hushmic" \
      --prefix PATH : ${lib.makeBinPath [ pipewire ]} \
      --suffix PATH : ${
        lib.makeBinPath [
          dbus
          ffmpeg-headless
          fontconfig
        ]
      } \
      --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath guiLibs} \
      --set HUSHMIC_PLUGIN_SO "$out/lib/ladspa/libdpdfnet_ladspa.so" \
      --set HUSHMIC_MODEL_DIR "$out/share/hushmic/models" \
      --set ORT_DYLIB_PATH "${onnxruntime}/lib/libonnxruntime.so" \
      --set HUSHMIC_TRAY_THEME_DIR "$out/share/icons"
  '';
  postFixup = ''
    patchelf --add-rpath "${lib.makeLibraryPath guiLibs}" "$out/bin/.hushmic-wrapped"
  '';
  meta = {
    description = "Real-time microphone noise suppression as a virtual mic";
    homepage = "https://github.com/Fovty/hushmic";
    license = with lib.licenses; [
      mit
      asl20
    ];
    mainProgram = "hushmic";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
