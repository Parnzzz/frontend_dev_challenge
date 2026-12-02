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