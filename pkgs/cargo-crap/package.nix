{
  lib,
  rustPlatform,
  fetchCrate,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cargo-crap";
  version = "0.11.0";

  src = fetchCrate {
    inherit (finalAttrs) pname version;
    hash = "sha256-pih16+ydFDDBT7KB8w0pTGugqt8l1KXZkbnzC9pw+lo=";
  };

  cargoHash = "sha256-N97v0lAk9QDktUrhCA02x6skmlJ2Jm5V1lKTPKs2kRM=";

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
