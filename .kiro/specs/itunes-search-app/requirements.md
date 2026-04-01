# Requirements Document

## Introduction

This document defines the requirements for an iTunes Search App built with Swift 6 and SwiftUI. The app allows users to search for songs via the Apple iTunes Search API, browse results with pagination, view song details with playback controls, and access album information. The app follows MVVM architecture, uses Swift concurrency, and provides an offline-first experience through SwiftData caching. The app consists of a Splash Screen, Songs Screen (Home), Song Details (Player) Screen, Album Screen, and a More Options bottom sheet.

## Glossary

- **App**: The iTunes Search iOS application built with Swift 6 and SwiftUI
- **Songs_Screen**: The home screen displaying search results and recently played songs
- **Player_Screen**: The song details screen with playback controls and timeline
- **Album_Screen**: The screen displaying songs belonging to a specific album
- **Splash_Screen**: The initial loading screen shown on app launch
- **More_Options_Sheet**: A bottom sheet presenting additional actions for a song
- **Search_Bar**: The text input component on the Songs_Screen for entering search queries
- **Network_Layer**: The abstracted networking module responsible for API communication, designed to be replaceable
- **Cache**: The local SwiftData persistence layer for offline-first data access
- **iTunes_API**: The Apple iTunes Search API at https://itunes.apple.com/search
- **Song**: A music track entity returned by the iTunes_API containing metadata such as title, artist, album, artwork, and preview URL
- **Pagination**: The mechanism for loading search results incrementally using the iTunes_API limit and offset parameters
- **Recently_Played_List**: An ordered collection of songs the user has played, stored in the Cache
- **View_Model**: An observable class following the MVVM pattern that manages screen state and business logic
- **Timeline**: A visual indicator on the Player_Screen showing current playback position and total duration

## Requirements

### Requirement 1: Splash Screen

**User Story:** As a user, I want to see a branded splash screen when the app launches, so that I have a polished first impression while the app initializes.

#### Acceptance Criteria

1. WHEN the App launches, THE Splash_Screen SHALL display the app branding and a loading indicator.
2. WHEN the App finishes initialization, THE Splash_Screen SHALL navigate to the Songs_Screen.
3. IF the Cache contains previously cached Song data, THEN THE App SHALL make the cached data available for display on the Songs_Screen before network requests complete.

### Requirement 2: Song Search

**User Story:** As a user, I want to search for songs by typing text into a search bar, so that I can find music I want to listen to.

#### Acceptance Criteria

1. THE Songs_Screen SHALL display a Search_Bar at the top of the screen.
2. WHEN the user submits a search query in the Search_Bar, THE App SHALL send a request to the iTunes_API with the query as the URL-encoded `term` parameter, `media` set to `music`, and `entity` set to `song`.
3. WHEN the iTunes_API returns results, THE Songs_Screen SHALL display a scrollable list of Song items showing the song title, artist name, and album artwork.
4. IF the iTunes_API returns an error, THEN THE Songs_Screen SHALL display a descriptive error message to the user.
5. IF the iTunes_API returns zero results, THEN THE Songs_Screen SHALL display an empty state message indicating no songs were found.

### Requirement 3: Search Results Pagination

**User Story:** As a user, I want search results to load incrementally as I scroll, so that I can browse large result sets without long initial load times.

#### Acceptance Criteria

1. WHEN the user submits a search query, THE App SHALL request the first page of results from the iTunes_API with a defined page size using the `limit` parameter.
2. WHEN the user scrolls near the bottom of the current results list, THE App SHALL request the next page of results from the iTunes_API.
3. WHILE the App is loading additional results, THE Songs_Screen SHALL display a loading indicator at the bottom of the list.
4. WHEN no more results are available from the iTunes_API, THE App SHALL stop requesting additional pages.

### Requirement 4: Offline-First Caching

**User Story:** As a user, I want previously loaded songs to be available offline, so that I can browse content without an active internet connection.

#### Acceptance Criteria

1. WHEN the iTunes_API returns Song results, THE Cache SHALL persist the Song data using SwiftData.
2. WHEN the App launches without network connectivity, THE Songs_Screen SHALL display cached Song data from the Cache.
3. WHEN the App regains network connectivity, THE App SHALL fetch fresh data from the iTunes_API and update the Cache.
4. THE Cache SHALL store Song metadata including title, artist name, album name, artwork URL, preview URL, and collection identifier.

### Requirement 5: Recently Played Songs

**User Story:** As a user, I want to see my most recently played songs on the home screen, so that I can quickly access music I have listened to before.

#### Acceptance Criteria

1. WHEN the user plays a Song on the Player_Screen, THE App SHALL add the Song to the Recently_Played_List in the Cache with a timestamp.
2. WHEN the Songs_Screen loads and no search query is active, THE Songs_Screen SHALL display the Recently_Played_List ordered by most recent first.
3. THE Recently_Played_List SHALL persist across app launches using the Cache.
4. WHEN the user taps a Song in the Recently_Played_List, THE App SHALL navigate to the Player_Screen for the selected Song.

### Requirement 6: Song Details and Playback

**User Story:** As a user, I want to view song details and control playback, so that I can listen to song previews and see information about the track.

#### Acceptance Criteria

1. WHEN the user taps a Song from the Songs_Screen, THE App SHALL navigate to the Player_Screen.
2. THE Player_Screen SHALL display the Song title, artist name, album name, and album artwork.
3. THE Player_Screen SHALL provide a play and pause control for the Song preview audio.
4. THE Player_Screen SHALL display a Timeline showing the current playback position and total duration of the Song preview.
5. THE Player_Screen SHALL provide forward and backward skip controls to navigate between songs in the current list.
6. THE Player_Screen SHALL provide a slider control on the Timeline allowing the user to seek to a specific playback position.
7. WHEN playback of the Song preview reaches the end, THE Player_Screen SHALL stop playback and reset the Timeline to the beginning.

### Requirement 7: More Options Bottom Sheet

**User Story:** As a user, I want to access additional actions for a song, so that I can perform contextual operations like viewing the album.

#### Acceptance Criteria

1. WHEN the user long-presses or taps a context menu trigger on a Song item, THE App SHALL present the More_Options_Sheet.
2. THE More_Options_Sheet SHALL display the Song title, artist name, and album artwork.
3. THE More_Options_Sheet SHALL provide an option to navigate to the Album_Screen for the Song's album.
4. WHEN the user taps outside the More_Options_Sheet or swipes it down, THE App SHALL dismiss the More_Options_Sheet.

### Requirement 8: Album Screen

**User Story:** As a user, I want to view all songs in an album, so that I can discover and play other tracks from the same collection.

#### Acceptance Criteria

1. WHEN the user navigates to the Album_Screen, THE App SHALL request songs from the iTunes_API filtered by the album's collection identifier using a lookup query.
2. THE Album_Screen SHALL display the album name, artist name, album artwork, and a list of Song items belonging to the album.
3. WHEN the user taps a Song on the Album_Screen, THE App SHALL navigate to the Player_Screen for the selected Song.
4. IF the iTunes_API request fails, THEN THE Album_Screen SHALL display cached Song data for the album from the Cache if available.

### Requirement 9: Network Abstraction Layer

**User Story:** As a developer, I want the API implementation to be abstracted behind a protocol, so that the networking layer can be replaced or mocked without affecting other layers.

#### Acceptance Criteria

1. THE Network_Layer SHALL define a Swift protocol that abstracts all iTunes_API communication.
2. THE App SHALL depend on the Network_Layer protocol rather than a concrete API implementation.
3. THE Network_Layer SHALL use Swift concurrency (async/await) for all asynchronous operations.
4. THE Network_Layer SHALL decode iTunes_API JSON responses into strongly-typed Swift model objects.
5. IF a network request fails, THEN THE Network_Layer SHALL return a typed error describing the failure reason.
6. THE Network_Layer protocol SHALL be injectable into View_Model instances to support unit testing with mock implementations.

### Requirement 10: MVVM Architecture

**User Story:** As a developer, I want the app to follow the MVVM architecture pattern, so that the codebase is maintainable, testable, and has clear separation of concerns.

#### Acceptance Criteria

1. THE App SHALL separate each screen's logic into a dedicated View_Model using the @Observable macro.
2. THE App SHALL implement views using SwiftUI that bind to View_Model published properties.
3. THE View_Model instances SHALL not import SwiftUI or depend on view-layer types.
4. THE View_Model instances SHALL be testable independently by injecting protocol-based dependencies.

### Requirement 11: JSON Response Parsing

**User Story:** As a developer, I want iTunes API JSON responses to be parsed into typed Swift models, so that the app can safely work with structured data.

#### Acceptance Criteria

1. WHEN the iTunes_API returns a JSON response, THE Network_Layer SHALL decode the response into a typed SearchResponse model containing an array of Song objects.
2. THE Song model SHALL conform to Codable for serialization and deserialization.
3. FOR ALL valid Song JSON objects, decoding then encoding then decoding SHALL produce an equivalent Song object (round-trip property).
4. IF the JSON response contains unexpected or missing fields, THEN THE Network_Layer SHALL handle the decoding gracefully without crashing.

### Requirement 12: Pull-to-Refresh

**User Story:** As a user, I want to pull down on the song list to refresh results, so that I can manually trigger a data update.

#### Acceptance Criteria

1. WHEN the user performs a pull-to-refresh gesture on the Songs_Screen, THE App SHALL re-execute the current search query against the iTunes_API.
2. WHEN the refresh completes, THE Songs_Screen SHALL update the displayed results with the fresh data.
3. IF the refresh request fails, THEN THE Songs_Screen SHALL retain the previously displayed results and show an error message.

### Requirement 13: State Management

**User Story:** As a user, I want clear visual feedback for loading, error, and empty states, so that I always understand what the app is doing.

#### Acceptance Criteria

1. WHILE the App is loading data from the iTunes_API, THE Songs_Screen SHALL display a loading indicator.
2. WHILE the App is loading data from the iTunes_API, THE Album_Screen SHALL display a loading indicator.
3. IF an unrecoverable error occurs during data loading, THEN THE App SHALL display an error state with a retry option.
4. THE App SHALL represent screen states as an explicit Swift enum with cases for loading, loaded, empty, and error.

### Requirement 14: Accessibility

**User Story:** As a user with accessibility needs, I want the app to support VoiceOver and Dynamic Type, so that I can use the app effectively with assistive technologies.

#### Acceptance Criteria

1. THE App SHALL provide accessibility labels for all interactive elements including playback controls, search bar, and song list items.
2. THE App SHALL support Dynamic Type for all text elements.
3. THE Player_Screen playback controls SHALL provide accessibility hints describing the action each control performs.
4. THE Song list items SHALL be navigable using VoiceOver gestures.

### Requirement 15: Testing

**User Story:** As a developer, I want comprehensive unit tests, so that I can verify the app's business logic and data handling are correct.

#### Acceptance Criteria

1. THE App SHALL include unit tests for all View_Model classes verifying state transitions and data transformations.
2. THE App SHALL include unit tests for the Network_Layer JSON decoding using mock responses.
3. THE App SHALL include unit tests for the Cache read and write operations.
4. THE App SHALL use mock implementations of the Network_Layer protocol in tests to avoid real API calls.
5. FOR ALL valid SearchResponse JSON payloads, decoding then encoding then decoding SHALL produce an equivalent SearchResponse object (round-trip property).