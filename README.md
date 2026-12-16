# Still Covered

Student: Fares Salem Basaleh

## App Description

Still Covered keeps the warranties of the things you own in one place. The user saves a product with its purchase date and warranty length, and the app shows the last day of cover and how much time is left. Warranties can be added, viewed, edited and deleted.

## Data Option

This project uses **Option A: REST API**, with its own simple server in the `server` folder. The server is written in Dart, needs no account, and saves the data in a JSON file.

The server and the app run at the same time, in two terminals. Both start from the project folder.

1. Install the packages:

   ```bash
   flutter pub get
   ```

2. Start the server and keep it running. The first run adds six sample products.

   ```bash
   dart run server/server.dart
   ```

3. In the second terminal, start the app on an Android emulator or in Chrome:

   ```bash
   flutter run
   ```

## Running the Tests

```bash
flutter test
```

The tests do not need a running server.

## Screenshots

| List | Form | Detail |
|---|---|---|
| ![List screen](screenshots/list_screen.png) | ![Form screen](screenshots/create_warranty_screen.png) | ![Detail screen](screenshots/detail_screen.png) |

| Loading state | Error state | Empty state |
|---|---|---|
| ![Loading state](screenshots/loading_state.png) | ![Error state](screenshots/error_state.png) | ![Empty state](screenshots/empty_state.png) |

## Reflection

**What was the hardest part?** The hardest part was keeping the list, detail and form screens the same after every change. The list uses a `FutureBuilder` to show loading and errors, but a `FutureBuilder` only knows about the request it was given, so it does not see later edits or deletions. I solved this by using it only for the loading request and keeping the items in one `ChangeNotifier` that all the screens read.

Dates were also harder than I expected. One month after 31 January has to be the last day of February, and the time left was wrong by one month until it was counted with real calendar months instead of an average month length.

**What would I improve?** I would add a notification before a warranty ends and a photo of the receipt. I would also save a copy of the list on the phone, so it can be opened when the server is off. The server has no login now, so it would need user accounts before other people could use it.
