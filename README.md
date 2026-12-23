# Sap Chorus
An offline poetic manuscript and timed spoken-verse workshop. Write and organize stanzas, move lines and stanzas, assign personal rhyme-family tags, inspect true word/line/character counts and approximate English syllables, time your reading and keep a rehearsal archive. No audio recording, microphone access, account or third-party packages. Core features do not require a network connection.

## Run
Open SapChorus.xcodeproj, select shared SapChorus scheme, choose an installed iPhone simulator. Deployment target iOS 18.0; Bundle com.maplecelesta.sapchorus. For a physical device configure your own signing team. Use current Xcode and SDK; no signing account is included.

## Workflow
Create a poem on the manuscript desk, type title and at least one line, optionally collection/notes, add and reorder lines or stanzas, add manual rhyme tags and save. Open the folio for Line atlas (metrics) and Rehearse reading. Start, pause, resume and save a take. Words per minute is title snapshot word count divided by real active elapsed time in minutes, not speech recognition. The estimated English syllables use vowel groups, a terminal-e correction and consonant-le exception; they are only heuristic. Holdings remain local; deleting poems leaves earlier take snapshots. Archive allows note edit and take deletion, achievements stay unlocked, settings toggle estimated syllables and ruled lines. 
JSON is written atomically to application support, corrupt input is protected. Settings stored in UserDefaults. Data model and pure metrics/timer in Models, storage in Services, app view model in ViewModels. 
## Testing
Use Xcode's test command for shared scheme; test one simulator at a time. Tests cover metrics, order, monotonic pause arithmetic, persistence and milestone rules, and UI create/read workflow. See SPEC.md and QA.md for verified actual runtime/device and limits. No publishing, distribution profile or real audio capture. Debug-only sample poem appears on final onboarding slide; Release contains none.

## Privacy policy
[Privacy Policy](https://youngkkid.github.io/ios-app-privacy-policies/sap-chorus/). Open Settings → Privacy Policy to read the published page inside a dedicated nonpersistent WebKit reader. If online loading fails, the bundled copy opens automatically; use Read policy offline to read that exact copy without an initial network request. Core app functionality and saved records remain local. Optional links in the policy open the default browser only when tapped.
