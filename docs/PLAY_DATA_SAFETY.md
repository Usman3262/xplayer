# Google Play Data safety — answers to paste

Use these answers for the phone app. Revisit if Firebase push or a new SDK is turned on.

## Overview

- Does the app collect or share user data? **Yes**
- Is all collected data encrypted in transit? **Yes** for our backend (HTTPS). Provider streams may be HTTP; that is the provider's server, not ours.
- Can users request deletion? **Yes** — in-app account delete, and guests keep data only on the device.

## Data types

| Play category | Collected | Shared | Optional | Purpose |
|---|---|---|---|---|
| Email address | Yes, if the user creates an account | No | Yes | Account management |
| User IDs | Yes, account id and random install id | No | Account optional | Account, support, fraud prevention |
| Other user content | Favorites / history if signed in; support messages | No | Yes | App functionality, support |
| App activity / diagnostics | Batched opens, plays (title name and item id), errors; scrubbed logs | No | Yes (admin flags) | Analytics, crash/diagnostics |
| Device or other IDs | Random install id; device model on signed-in check-in; push token if notifications are on | No | Push optional | App functionality |
| Approximate / precise location | No | — | — | — |
| Financial info | No. Plans are granted manually; the app does not take card payments | — | — | — |
| Photos, contacts, mic, files outside app storage | No | — | — | — |

"Shared" means sent to a third party for their own use. Supabase, TMDB (server-side) and optional Firebase are processors for running the app.

## Security practices

- Data is encrypted in transit to our backend
- Users can request deletion in the app
- Independent security review: not yet (personal project)

## Account deletion URL

Until the public website exists, state that deletion is in the app: Settings → account delete. Add the website URL in Phase 11.
