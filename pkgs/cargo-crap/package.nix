{
  lib,
  rustPlatform,
  fetchCrate,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "cargo-crap";
  version = "0.13.0";

  src = fetchCrate {
    inherit (finalAttrs) pname version;
    hash = "sha256-g3zpw8CXTp3KrFhtONdgU1wvVORUvnqmS9h4TBF9aww=";
  };

  cargoHash = "sha256-dY4oZhZ0BUNUY7p41yq8D6iR8oCr/MlMtsyZrtodY5s=";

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
