{
  lib,
  rustPlatform,
  fetchCrate,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cargo-crap";
  version = "0.9.0";

  src = fetchCrate {
    inherit (finalAttrs) pname version;
    hash = "sha256-agntJXi0OaYoYm/BOHWNGpGAHrvSUvk3BL+p0FpojDI=";
  };

  cargoHash = "sha256-cXwnuQDhEBLLS32G90q+b/pvnb0rcrTsMOCMQTMwlmk=";

  buildFeatures = [ "triage" ];

  meta = {
    description = "Change Risk Anti-Patterns (CRAP) metric for Rust projects";
    homepage = "https://github.com/minikin/cargo-crap";
    changelog = "https://github.com/minikin/cargo-crap/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = [ ];
    mainProgram = "cargo-crap";
  };
})
