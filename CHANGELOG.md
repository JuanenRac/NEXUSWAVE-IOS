# Changelog

## [Unreleased]

## [0.0.1] - First version of the iPhone application

### Added

- Port of NEXUSWAVE-ANDROID: connection to NEXUSWAVE-SERVER over HTTPS only (port 18543 when none is written), with the certificate fixed by its SHA-256 fingerprint, the state of the link and of the nodes, several saved servers, sign-in with the roles of the server and an optional second factor or read token, "remember me" in the Keychain, the colour themes of NEXUSWAVE-STUDIO, help and about, in eight languages.
- Unit tests on macOS, including the pinned certificate against a TLS server, a build for the iPhone simulator and a manual workflow that builds the application unsigned. Not tried on an iPhone.
