# Changelog

## [Unreleased]

- Project manifest: maturity `functional` and evidence `simulator`, shown by the README files and the banner. Tried with automated tests and simulation, not on real hardware.

### Changed

- The CI runs on pushes to main only, as in the other repositories.

## [0.0.1] - First version of the iPhone application

### Added

- Port of NEXUSWAVE-ANDROID: connection to NEXUSWAVE-SERVER over HTTPS only (port 18543 when none is written), with the certificate fixed by its SHA-256 fingerprint, the state of the link and of the nodes, several saved servers, sign-in with the roles of the server and an optional second factor or read token, "remember me" in the Keychain, the colour themes of NEXUSWAVE-STUDIO, help and about, in eight languages.
- Alarms with their title and action (the catalogue of NEXUSWAVE-CORE), the reading that raised one, the mark of simulated values, since when it is active and, in the latest changes, when each happened, who acknowledged it and how long it lasted; audio and RDS of each node, main and backup chains and orders to nodes. Every order asks for confirmation. Starting a transmitter switches RF on: it is offered only after a switch that is off on every visit, and only that order carries the confirmation the server asks for. Restarting a node is offered to administrators and technicians only.
- Updates for administrators and technicians as their role allows (state, checking GitHub, sending a signed package, installing or going back after a confirmation) and the encrypted backup for administrators, saved to a file of the phone.
- Unit tests on macOS, including the pinned certificate against a TLS server, a build for the iPhone simulator and a manual workflow that builds the application unsigned. Not tried on an iPhone.
