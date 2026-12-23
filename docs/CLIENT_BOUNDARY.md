# Client boundary

The app watches and operates through the server. It has no real-time critical function and it does not talk to equipment directly. Without a connection it shows that the data is old or missing and keeps no order to send later.

## Connection

HTTPS only, port 18543 unless another is written. A certificate made by the installation is accepted by its SHA-256 fingerprint. No redirect is followed. The health route gets no secret.

## Accounts

- Sign-in with user name, password and, when asked, a one-time code; or an optional read token. Both tokens live in memory only and the session is only sent to the address and certificate that gave it.
- "Remember me" is off by default and keeps the user and the password in the Keychain of the phone, readable only while it is unlocked and never copied to another one.
- The role decides what is offered; the server decides again on every request.

## Alarms, audio, chains and orders

- Alarms, the audio chain and the main and backup chains are read with the rest of the state, every few seconds while the application is on screen. A server without one of these routes is said not to give that data.
- Operators, technicians and administrators acknowledge alarms, order the chains and order nodes; observers and a read token only read. Restarting a node is offered to technicians and administrators only. The server decides again.
- Every order asks for confirmation and none is kept to be sent later. `transmitter.start` is the one order that switches RF on: a switch that is off on every visit (and after leaving the application) has to be on, and only that order carries `confirm`.

## Updates and backup

- Administrators and technicians see updates; only an administrator installs, goes back and makes backups. Updates do what the server has switched on, and installing or going back asks for confirmation.
- A backup is received encrypted and saved where the person chooses. Restoring is left to the console.

## Differences from the Android application

- There is no Apple Watch application, so the session is not handed over to a watch.

Tried only with unit tests on macOS and a build for the iPhone simulator: not on an iPhone.
