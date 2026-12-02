### RES-101 · Search shows results for the wrong query

## Root Cause
Multiple asynchronous search requests could execute concurrently.
Since there was no mechanism to ensure that only the latest request could update the search results,
an older request could finish after a newer request and overwrite its results.
This caused the UI to display results for a previous query instead of the latest user input.

## Fix
Implemented a 300ms debounce to reduce unnecessary API calls and a request ID mechanism to ensure that only the latest search request can update the search results and loading state.

### RES-102 · Crash after leaving My orders

## Root Cause
The screen attempted to call setState() after the widget had been disposed.
The callback did not check whether the widget was still mounted before updating its state,
resulting in a setState() called after dispose() exception when the user navigated away from the My Orders screen.

## Fix
Added a mounted check before calling setState() to ensure that the widget is still part of the widget tree before updating its state.

### RES-103 — Requests pile up after browsing deal details

## Root Cause

Each DealDetailsController registered a GetX ever() Worker listening to cartService.itemCount in onInit(). However, the Worker was not stored or disposed when the controller was closed.
The ever() worker registered a listener on the shared cartService.itemCount observable every time a Deal Details controller was initialized. However, the worker was not disposed when the controller was closed.

## Fix

Store the Worker returned by ever() and dispose of it in the controller's onClose() lifecycle method.


### RES-104 · Duplicate deals in the home feed

## Root Cause
Concurrent pagination and refresh requests caused inconsistent feed state. (Race Condition)

## Fix
Implemented a request generation ID to track refresh operations and prevent outdated pagination responses from modifying the current feed.

When a refresh starts, the generation ID is incremented. Each pagination request captures the current generation ID and checks whether it is still valid before updating the feed.

Only responses belonging to the current generation are allowed to update the feed.

### RES-105 · Home feed is janky and memory keeps climbing

## Root Cause
- The entire Scaffold was wrapped in a single Obx. Since scrollOffset was updated continuously during scrolling, the entire home screen, including the feed and deal cards, was rebuilt repeatedly.
- The home feed used a ListView with a predefined list of children, which caused all deal card widgets to be created upfront instead of lazily building only the visible items.
- Deal images were loaded without specifying memory decode dimensions. Large source images could therefore consume more memory than necessary when displayed in smaller card layouts.

## Fix

- Scoped GetX Obx widgets to specific UI components, such as the AppBar and Floating Action Button, instead of wrapping the entire Scaffold.
- Replaced the predefined list of children with CustomScrollView and SliverList using SliverChildBuilderDelegate. This allows deal cards to be built on demand instead of creating all items upfront.
- Configured image decoding dimensions (memCacheWidth and memCacheHeight)

## Verification
# Performance Evidence
- Test environment:
    - Device : Vivo 19s
    - Mode : Debug

- Result Jank(slow frame) in every scroll &  low FPS

### RES-106 · Wrong pickup times; "Pickup today" filter misses deals

## Root Cause
- Pickup timestamps were formatted directly without converting them from UTC to local time
- The PickupWindow.isToday getter compared pickup dates using UTC timestamps instead of local dates.

## Fix
- Converted UTC pickup timestamps to local time using DateTime.toLocal() before formatting them for display.
- Updated the PickupWindow.isToday getter to compare pickup dates using local dates.

### RES-107 · Deep link opens to a crash

## Root Cause
The Deal Details screen expected to receive a DealModel through Get.arguments. However, opening the screen via a deep link only provided the id and source through URL parameters, causing Get.arguments to return null.

## Fix
- When opened via a deep link, retrieve the deal ID from Get.parameters and fetch the corresponding deal using dealRepo.fetchById(id).
- Added loading and error states to handle asynchronous data loading and prevent accessing the deal before it is initialized.

### F-1 · Live flash-sale countdowns
- Replaced the static "Ends soon" badge with a live countdown (mm:ss or hh:mm:ss) across the flash rail, home feed cards, and deal details screen.
- Updated the deal state to "Expired" when the countdown reaches zero.
- Disabled adding expired deals to the bag and automatically removed expired deals from the cart with a visible notification.
- Scoped countdown updates to the countdown text to avoid unnecessary card and list rebuilds.


### F-2 Impression tracking

- Wrapped each DealCard with VisibilityDetector to monitor its visible fraction.
- Added updateVisibility() to AnalyticsService to track visibility changes.
- An impression is recorded only when a deal is at least 50% visible continuously for 1 second.
- Used a Timer to ensure the visibility duration requirement is met. The timer is cancelled if visibility drops below 50% before the duration completes.
- Used a session-level Set of deal IDs to prevent duplicate impressions across different screens.
- Included the following properties in each deal_impression event:
- Implemented event batching using FakeApiService.sendAnalyticsBatch(). Events are sent when either 10 events have accumulated or 15 seconds have passed since the first unsent event.
