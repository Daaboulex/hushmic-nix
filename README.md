# HushMic for NixOS

This flake packages [HushMic](https://github.com/Fovty/HushMic) for x86_64 and ARM64 Linux so the virtual microphone and file cleaner can use the same two DPDFNet models.

## Install

Try it from a desktop session with PipeWire and WirePlumber running.

```sh
nix run github:Daaboulex/hushmic-nix
```

To install it in a NixOS flake, add this input.

```nix
{
  inputs.hushmic = {
    url = "github:Daaboulex/hushmic-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

Pass the inputs to a module and add the package.

```nix
{ inputs, pkgs, ... }:
{
  nixpkgs.overlays = [ inputs.hushmic.overlays.default ];
  environment.systemPackages = [ pkgs.hushmic ];
}
```

## Use

Start HushMic, select the physical microphone in its window, then select HushMic as the input in the calling app.
If a user service already starts `hushmic --tray`, leave the app's own login switch off.

To clean a recording, run `hushmic clean interview.wav --model quality`.
It writes a separate copy beside the original.
Use `--model light` to reduce CPU use.

## Verification

Run `nix flake check` to build the package and clean generated audio with both models.
This exercises the file cleaner without a microphone.
To check the live path, record from the HushMic input and listen to the result.

See [the engine and test choices](docs/engines.md) for the architecture difference and test exclusions.

## License

The [MIT license](LICENSE) covers this packaging.
HushMic is available under MIT or Apache 2.0.
The [DPDFNet models](https://huggingface.co/Ceva-IP/DPDFNet) have their own terms.
