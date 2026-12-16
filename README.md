# Still Covered

Lab Final, Mobile Application Development, Section 250

Student: Fares Salem Basaleh

## Application Description

Still Covered keeps the warranties of the things you own in one place. When a product breaks, the first question is whether it is still covered. The answer is usually on a receipt that is hard to find.

The user saves a product with its purchase date and warranty length. The app calculates the last day of cover and shows how much time is left. It is meant for anyone who buys electronics, appliances, tools or furniture and wants to use a warranty before it ends.

## Main Features

- Add, view, edit and delete warranties. All changes are saved by a REST API.
- A dial on every product shows the share of the warranty that is left. Teal means covered, amber means 30 days or less, and red means expired.
- Tabs for all, covered, ending soon and expired warranties, each with a count.
- A summary of how many products are covered and what they cost.
- One form for creating and editing, with validation and a preview of the last day of cover.
- A confirmation dialog before a warranty is deleted.
- Loading, error (with Retry) and empty states on the list screen.
- Theme and sort order settings that are still there after a restart.

## Data Layer

This project uses **Option A: REST API**, with its own simple server. The server is in the `server` folder. It is written in Dart, needs no extra packages and no account, and saves the data in `server/data/warranties.json`.

| Operation | Request | Used by |
|---|---|---|
| Read list | `GET /warranties` | List screen |
| Read one | `GET /warranties/{id}` | Detail screen |
| Create | `POST /warranties` | Form screen |
| Update | `PUT /warranties/{id}` | Form screen |
| Delete | `DELETE /warranties/{id}` | Detail screen |

How the data moves through the app:

1. `WarrantyRepository` sends the requests with the `http` package and turns JSON into `Warranty` objects. It also turns every failure into a message the user can read.
2. `WarrantyStore` is a `ChangeNotifier` that holds the only copy of the list. It changes the list after the server accepts a change, then calls `notifyListeners()`.
3. The list, detail and form screens use the store, so they always show the same data. The list screen passes the store's load request to a `FutureBuilder` for the loading and error states.

The server has no login. It is meant for a demonstration on a trusted network and not for public use.

## Technologies Used

- Flutter 3.38 and Dart 3.10, with Material 3
- `http` for the REST API
- `shared_preferences` for the saved settings
- `flutter_test` for the tests
- Poppins font (SIL Open Font License, see `assets/fonts/OFL.txt`)

## Project Structure

```
lib/
  main.dart        creates the repository, store and settings
  models/          Warranty (fromJson, toJson), validation rules, sort orders
  repositories/    REST requests and the server address
  providers/       WarrantyStore and AppSettings (ChangeNotifier), AppScope
  screens/         list, detail, form and settings
  widgets/         drawer, warranty card, coverage dial, messages
  theme/           light and dark themes
server/            the REST server and its sample data
test/              unit, server and screen tests
screenshots/       images used in this file
```

## Installation and Setup

Flutter 3.38 or newer is required. In the project folder, run:

```bash
flutter pub get
```

## Running the Application

The server and the app run at the same time, in two terminals. Both commands start from the project folder.

1. Start the server. The first run creates six sample products.

   ```bash
   dart run server/server.dart
   ```

2. Start the app on an Android emulator or in Chrome.

   ```bash
   flutter run
   ```

The app finds the server by itself on the Android emulator (`http://10.0.2.2:8080`) and in Chrome (`http://localhost:8080`).

On a physical phone, connect the phone and the computer to the same Wi-Fi and give the app the computer's address:

```bash
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080
```

To see each state of the list screen:

| State | How to see it |
|---|---|
| Loading | Start the server with `dart run server/server.dart --delay=4000`, then open the app |
| Error | Stop the server with Ctrl+C, then open the app. The message appears within 10 seconds. Start the server again and press Retry |
| Empty | Start the server with `dart run server/server.dart --file=server/data/empty.json`, then open the app |

To get the sample products back, stop the server, delete `server/data/warranties.json` and start the server again.

## Running Tests

```bash
flutter analyze
flutter test
```

The tests do not need a running server. They cover the model, validation, sorting, the store, saved settings, all list states, and the create, edit and delete flows. One group starts the real server on a free port and checks that changes are still there after it restarts.

## Screenshots

Taken from the release build on an Android emulator (Pixel 3 XL, API 34).

| List | Detail | Create form |
|---|---|---|
| ![List screen](screenshots/list_screen.png) | ![Detail screen](screenshots/detail_screen.png) | ![Create form](screenshots/create_warranty_screen.png) |

| Validation | Edit form | Delete confirmation |
|---|---|---|
| ![Form validation messages](screenshots/form_validation.png) | ![Edit form](screenshots/edit_warranty_screen.png) | ![Delete confirmation](screenshots/delete_confirmation.png) |

| Loading state | Error state | Empty state |
|---|---|---|
| ![Loading state](screenshots/loading_state.png) | ![Error state](screenshots/error_state.png) | ![Empty state](screenshots/empty_state.png) |

| Drawer | Settings | Dark theme after a restart |
|---|---|---|
| ![Navigation drawer](screenshots/navigation_drawer.png) | ![Settings screen](screenshots/settings_screen.png) | ![Dark theme](screenshots/dark_theme.png) |

## Reflection

**What was the hardest part?** The hardest part was keeping the list, detail and form screens the same after every change. The list uses a `FutureBuilder` to show loading and errors, but a `FutureBuilder` only knows about the request it was given, so it does not see later edits or deletions. I solved this by using it only for the loading request and keeping the items in one `ChangeNotifier` that all the screens read.

Dates were also harder than I expected. One month after 31 January has to be the last day of February, and the time left was wrong by one month until it was counted with real calendar months instead of an average month length.

**What would I improve?** I would add a notification before a warranty ends and a photo of the receipt. I would also save a copy of the list on the phone, so it can be opened when the server is off. The server has no login now, so it would need user accounts before other people could use it.
