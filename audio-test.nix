{
  runCommand,
  ffmpeg-headless,
  hushmic,
  jq,
}:
runCommand "hushmic-audio"
  {
    nativeBuildInputs = [
      ffmpeg-headless
      hushmic
      jq
    ];
  }
  ''
    set -euo pipefail
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    hushmic --version | grep -Fx 'hushmic ${hushmic.version}'
    test -s ${hushmic}/lib/ladspa/libdpdfnet_ladspa.so
    ffmpeg -v error -f lavfi -i anoisesrc=r=48000:d=1:s=42:a=0.2 input.wav
    ffmpeg -v error -i input.wav -f s16le input.raw
    for model in light quality; do
      hushmic clean input.wav --model "$model" --strength strong --out "$model" --json > report.json
      jq -e --arg model "$model" '
        .model == $model and .problem == null and .damaged_at == null and .tracks == 1
      ' report.json
      ffmpeg -v error -i "$(jq -er .output report.json)" -f s16le "$model.raw"
      test "$(stat -c %s "$model.raw")" = "$(stat -c %s input.raw)"
      test "$(sha256sum < "$model.raw")" != "$(sha256sum < input.raw)"
      test "$(tr -d '\000' < "$model.raw" | wc -c)" -gt 0
    done
    touch "$out"
  ''
