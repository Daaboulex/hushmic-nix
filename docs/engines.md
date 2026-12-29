# Engine selection

HushMic can use its native engine on Linux x86_64 with AVX2 and FMA.
The package supplies ONNX Runtime on both architectures so a machine without that engine can still process audio.
The two ONNX models and their matching native weights are pinned separately from the application release.

An upstream diagnostic test forces the native path with ONNX absent.
On ARM64 the loader rejects the platform before it tries to open a weights file.
The packaging changes only that test's expected error on ARM64.
Remove the substitution when upstream handles this distinction or builds a native ARM64 engine.
A changed assertion stops the patch at build time.

The package follows the [upstream recipe](https://github.com/Fovty/hushmic-nix) for the unit test selection.
Three file tests need missing WAV fixtures.
Two tests rely on the host name or restarting a replaced executable through the process filesystem.
A scheduler test assumes normal priority, which a low priority build lacks.
The integration suite uses a fixed system path for utilities outside the Nix sandbox.
The separate audio check exercises the installed program and the models it actually ships.
