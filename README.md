# Financial Health Check app

An iOS questionnaire app that assesses a user’s financial health based on a few financial questions provided via Peaks’ API. 

The server controls the questions, order, and count per session. The app supports single-choice, multiple-choice, and numerical questions with appropriate error handling, inline validation feedback, and alerts for invalid answer attempts.

The app architecture is constructed around the relevant design patterns and coding practices.
The networking layer and app structure are based on the provided API specification.
The UI is based on the design system supplied by Peaks: https://www.figma.com/design/tsZG88sqkyNUB8EQhLdZMZ/iOS-Assignment-Design-System-v4

## App preview

![The Financial Health Check intro, questionnaire, and result screens displayed side by side](Documentation/app-flow.png)

## How to run the project

### Requirements

- Xcode 26.6, which is the version used to develop and test the project, or a compatible version
- A simulator or physical device running iOS 18.6 or later
- An internet connection for the live questionnaire

### Running the app

1.  Unzip the provided ZIP file or clone the repository.
2.  Open `Financial Health Check.xcodeproj` in Xcode.
3.  Select the `Financial Health Check` scheme at the top of the screen.
4.  Choose where to run the app:
    - If running on the simulator, choose an iPhone simulator with iOS 18.6 or later.
    - If running on a physical device, connect or wirelessly pair the device with the Mac running Xcode.
5.  Click on the run button at the top left of the screen, press `Command-R` or select Product → Run.
6.  If you're running on a physical device and it is not already in Developer Mode, Xcode may prompt you to enable it. Go to Settings → Privacy & Security → Developer Mode (at the bottom of the list) → turn Developer Mode on → Restart → swipe up to continue after the restart → Enable → enter your phone passcode.
7.  Depending on the signing setup, select your own development team under **Signing & Capabilities**. If iOS reports that a personally signed app comes from an untrusted developer, go to Settings → General → VPN & Device Management, select the developer profile associated with the Apple ID used to sign the app, and choose **Trust**.

Step 6 enables development and debugging capabilities that are normally unavailable, so it is reasonable to turn Developer Mode off again after testing if you do not otherwise use the device for development.
The warning described in Step 7 is intended to prevent untrusted, development-signed software from running without the device owner's approval. This app stores only its session identifier in `UserDefaults` and communicates with the questionnaire API while it is being used.

If you want a smoother-running app, you can disconnect it from Xcode after it has been installed on your physical device: stop the Debug session in Xcode, force quit the instance of the app on your device, and then open it again. It may run faster without the live debugger and runtime diagnostics attached. A Release build should be used when representative performance measurements are important.

### Running the tests

With the project open and the `Financial Health Check` scheme selected in Xcode, press `Command-U` or select Product → Test.

The unit and UI tests use fake or stubbed networking rather than depending on the actual server. This keeps the tests deterministic and allows offline, validation, and failure scenarios to be reproduced reliably.

## Architecture and key decisions

The project uses a lightweight MVVM-style architecture with a state machine controlling the main application flow.

### Project structure

- `Financial_Health_CheckApp.swift`
    -> This is the app entry point.
    -> We construct and inject a manager here via `AppConfiguration` (for separation of concerns and clean testing) and pass it to `ContentView.swift`.
    
- `ContentView.swift`
    -> This is the app's root view. This is why it is not in the "Views" folder even though it is of course a view.
    -> It displays the correct view depending on whether the app is performing its initial restoration or starting a session, and which phase is active.

- `Views` (IntroView, QuestionView, ResultView, ServerLoadingView, plus the PulsatingIcon, QuestionAnswerControls, and QuestionAnswerState helpers)
    -> This folder contains the intro, questionnaire, loading, and result screens as well as their "helpers".
    -> Views receive data and closures from the view model rather than contacting the API directly.
    -> Temporary UI state, such as the currently selected answer, remains local to the relevant view.
  
- `Models` (SessionRequest, SessionResponse, SessionResponseValidation)
    -> This folder contains the request and response models used by the API.
    -> Encodes answers and decodes questions, progress, results, and server errors.
    -> Validates the server responses before they are displayed to the user to avoid malformed UI.

- `Networking` (APIClient, HealthCheckAPI)
    -> `HealthCheckAPI` defines the networking protocol so that tests can use fakes.
    -> `APIClient` implements that contract using `URLSession` and Swift concurrency with `async`/`await`.
    -> HTTP, decoding, and transport errors are converted into typed errors that are later displayed in human-readable text.

- `ViewModels` (HealthCheckManager, HealthCheckErrorMapper, HealthCheckPhase)
    -> `HealthCheckManager` is the main view model.
    -> It starts and restores sessions, submits answers, manages loading state, and exposes recoverable errors.
    -> `HealthCheckErrorMapper` translates these domain-heavy errors into clear human-readable messages and gives them appropriate recovery actions that the UI later picks up.
    -> `HealthCheckPhase` represents the mutually exclusive idle, question, and completed states.

- `AppStyle`
    -> Contains the app’s colors, typography, dimensions, control styles, opacity values, and animation settings.
    -> Keeping these values in one place makes the codebase cleaner and more readable. It also allows for easier design-system updates and keeps the UI consistent as the project grows.
    
- `AppConfiguration`
    -> Custom configuration used for the networking fakes. It allows us to inject the appropriate dependencies smoothly depending on the process that is running. 

### Session persistence

The client generates a UUID before starting a questionnaire and saves it in `UserDefaults`.

On the next launch, the app sends the same UUID to the server. The server remains the source of truth and returns the current question or completed result. This allows our session to survive a force quit.

Only the session identifier is persisted locally. Questionnaire progress and the current state are managed by the server — we do not keep local copies of questions or submitted answers, to avoid introducing unnecessary complexity and possible conflicts.

Selecting **Finish** removes the stored UUID and brings the user back to the intro screen. Selecting **Retake** creates and persists a new UUID and immediately contacts the server to start another questionnaire.

Here, a force quit means terminating the app process and then launching the installed app again. It does not mean deleting the app, which would also remove the `UserDefaults` value stored by the app.

### State-driven navigation

We use the state-machine design pattern in order to switch over `HealthCheckPhase` smoothly. `ContentView` displays `ServerLoadingView` during the initial restoration and while starting or resuming a session from the idle phase. Otherwise, it switches over the current phase and displays `IntroView`, `QuestionView`, or `ResultView`. During an answer submission, `QuestionView` stays visible while its controls and submit button are disabled.

Using an enum prevents invalid UI combinations, such as displaying a question and result simultaneously.

### Server-response validation

Instead of displaying the decoded JSON immediately, the app first checks that the response forms a coherent state, including:

- The returned session ID matches the requested session.
- Progress values are valid.
- An in-progress session contains a question and no result.
- A completed session contains a result and no question.
- Choice questions contain options with unique IDs.
- Selection and numerical limits are valid.
- Result scores are between 0 and 100.

This way, malformed responses are treated as recoverable errors and are rejected before they can incorrectly replace the current UI state.

### Answer validation

Answer validation is kept outside the SwiftUI layout code in `QuestionAnswerEvaluator`.

It handles:

- Required and optional questions
- Numerical parsing and range validation
- Locale-aware decimal separators
- Negative numbers
- Minimum and maximum multiple-choice selections
- Conversion from temporary view state into the API’s `Answer` type

While an answer is being submitted, all answer controls are disabled so the submitted value cannot diverge from what remains visible on screen.

### Dependency injection

`HealthCheckManager` receives a `HealthCheckAPI` and `UserDefaults` instance through its initializer.

Production uses `APIClient` and standard user defaults. Tests provide fake networking and isolated storage. This keeps the view model testable without introducing a dependency-injection framework.

`AppConfiguration` selects a deterministic fake API when the app is launched by UI tests.

### Error handling

The app handles:

- Offline and connection failures
- Timeouts
- Lost connections
- HTTP and API-specific errors
- Decoding errors
- Invalid server-response shapes
- Missing server sessions and invalid locally persisted session identifiers

After an ambiguous submission failure, the app presents a Reload action. Choosing it reloads the current session instead of automatically resending the answer. This avoids accidentally submitting an answer twice when the server may already have accepted the first request.

## Assumptions and trade-offs

### The server is the source of truth

The basic assumption of the app is that the server is the ultimate source of truth. It manages session progress and can restore it using the client-generated UUID.

Persisting only the UUID keeps local storage simple and avoids synchronization problems. The trade-off is that restoring a session requires an internet connection.

### Fixed intro text

The intro follows the supplied design and always displays “5 questions, 2 minutes.” The actual question progress uses the values returned by the server.

This assumes the current questionnaire will always contain five questions, as shown in the supplied design and API examples. This is due to the fact that the app doesn't contact the server at this stage—the server is first contacted when the user clicks "Start". Since we were only provided with the "start or resume session" and "submit answer" endpoints, there was no way for us to inquire about the total number of questions without also starting the questionnaire. The trade-off is that this text might become outdated if the server starts sending questionnaires with a different total. In this scenario, the API could provide a separate questionnaire-metadata endpoint, or the app could begin the session earlier and redesign the intro flow around the returned state.

### Persistence choice

`UserDefaults` is used because the stored UUID is small and non-sensitive. Keychain or database storage would add complexity without providing a meaningful benefit for this value.

### One active session

The app supports one persisted questionnaire session at a time. Supporting multiple saved assessments would require a different persistence model and a broader app structure that was not required by the assignment.

### Optional questions

An unanswered optional question is submitted as JSON `null`. This is based on the API supporting required and optional questions, although the supplied answer specification does not define a separate skip payload. This is therefore an implementation assumption that should be confirmed with the API owner.


### UI architecture

A single flow-level view model was chosen instead of creating a separate view model for every screen. Most screens are small and primarily render input data, so additional observable objects would add files and coordination without reducing complexity.

The question view keeps temporary answer state locally while reusable parsing and validation logic remains separate and unit-testable.

### Design and accessibility

The visual implementation prioritizes fidelity to the provided design system while using native SwiftUI controls, accessibility traits, hints, and identifiers.

Typography currently uses fixed design-token sizes. For a production application, I would consider migrating these tokens to scalable text styles and testing the complete interface across all Dynamic Type sizes.

### Minimum deployment target

The current deployment target is iOS 18.6, which matches the environment in which the app was developed and tested. Supporting older versions is possible, but it would require additional compatibility and UI testing. For a production application, I would consider lowering the deployment target so that we can support a broader range of users.

## Future developments

If this project were developed beyond the scope of the assignment, I would focus on the following improvements:

- Add a questionnaire metadata endpoint so that the intro can display the real question count and estimated completion time without starting a session.
- Agree on and document an explicit API contract for skipping optional questions instead of relying on JSON `null` as an assumption.
- Replace the fixed typography sizes with scalable text styles, then test every screen at larger Dynamic Type sizes and with VoiceOver.
- Test and, where practical, lower the minimum deployment target so that the app can support a broader range of devices.
- Expand the UI-test scenarios to cover relaunching an active session, successfully recovering after a temporary network error, and each supported question type.

## Libraries and dependencies

The project has no third-party dependencies.

It uses Apple frameworks only:

- `SwiftUI` for the interface and animations
- `Foundation` and `URLSession` for networking, encoding, decoding, UUIDs, and persistence
- `Combine` for the observable view-model state
- `Swift Testing` for unit tests
- `XCTest` for UI tests

I chose not to add third-party networking, persistence, or dependency-injection libraries because the required behavior is small enough to implement clearly with the native SDK. Introducing external dependencies and libraries would add unnecessary complexity and increase the setup time.

## Testing

The test suite covers:

- Request construction and answer encoding
- Response and error decoding
- HTTP and transport failures
- Server-response validation for session identity, progress, question shape, limits, and results
- Session creation, restoration, restart, and clearing
- Session persistence across view-model recreation
- Submission and reconciliation behavior
- Required and optional answers
- Multiple-choice limits
- Numerical parsing, negative values, and range validation
- Main UI flows
- Offline error presentation and the availability of recovery controls

UI tests use deterministic scenarios selected through launch arguments and do not rely on the actual production API.

## Time spent

Approximately 20 hours over 6 days.

Approximate breakdown:

- Initial API integration and models: 2h
- Questionnaire flow and validation: 3h
- UI and design-system implementation: 4h
- Error handling and session restoration: 4h
- Unit and UI testing: 2h
- Refactoring, accessibility, and documentation: 6h
