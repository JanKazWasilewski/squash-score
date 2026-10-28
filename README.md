# Squash Score

Squash Score is a Garmin Connect IQ watch app that keeps the score of a squash match and saves it as a squash activity in Garmin Connect.

It is available for free in the Connect IQ Store: [https://apps.garmin.com/apps/80287e9c-0062-422c-8de5-584ea1af169e](https://apps.garmin.com/apps/80287e9c-0062-422c-8de5-584ea1af169e).

## Features

- PAR scoring to 11 points (configurable, e.g. 15), a game is won by two clear points
- Best of 1, 3 or 5 games, or endless mode
- Shows who serves; the receiver who wins a rally takes over the serve
- Undo the last rally
- Match duration and heart rate on screen
- Saves the match as a squash activity with one lap per game, so heart rate per game is visible in Garmin Connect
- Game score and rally count per lap, match score and total rallies in the activity summary

Controls: DOWN (or tap the bottom half) = your point, UP (or tap the top half) = opponent's point, BACK = undo, START = menu (finish, reset or exit the match).

## Origin

This app is a fork of [Badminton](https://github.com/matco/badminton) by Matthieu Corageoud (matco), released into the public domain under the Unlicense. Thank you for the excellent base: the rally-point scoring engine, activity recording and most of the user interface come from that project.

## Building

Build with the Connect IQ SDK (Monkey C extension for VS Code, or `monkeyc` from the command line) for a supported device, for example `fenix7xpro`.

## License

Released into the public domain under the Unlicense, like the original project. See `LICENSE`.
