# Notifications

iOS shows the app icon on every notification.

## Working now: pickup reminders

The phone schedules these itself, 30 minutes before a pickup window closes. Permission is asked after a first reservation or listing. They are brought up to date whenever the app is opened or an order is changed, so a change made on the other person's phone is picked up the next time this app opens.

## To turn on: order and message alerts

| Who | Alert |
| --- | --- |
| Restaurant | New order, order cancelled, new message |
| Customer | Order confirmed (paid orders), food ready, order cancelled, new message |

The code is written and **not yet tested against Apple or the live database**.

1. **Apple:** in the developer account, Keys, create a key with *Apple Push Notifications service*. Download the `.p8` file (it downloads once) and note the Key ID. Never add it to this repository.
2. **Xcode:** target RePlate, Signing & Capabilities, add *Push Notifications*. This needs a paid developer membership.
3. **Supabase SQL Editor:** run `supabase/push_setup.sql`.
4. **Deploy:** `supabase functions deploy send-push --no-verify-jwt`
5. **Secrets** (Edge Functions, Secrets): `APNS_KEY` (the whole `.p8` text), `APNS_KEY_ID`, `APNS_TEAM_ID` = `UBP8JR5HB5`, `APNS_TOPIC` = `com.JyotikaMithil.RePlate`, and `PUSH_WEBHOOK_SECRET` (a long random string).
6. **Database Webhooks:** make two, both calling the `send-push` function with the header `x-webhook-secret: <the same string>`: table `orders` on insert and update, and table `messages` on insert.
7. **App:** set `FeatureFlags.pushAlerts = true` in `Safety.swift`.
8. **Privacy:** add *Device ID* to `PrivacyInfo.xcprivacy` and the App Privacy answers, and mention notification tokens in the privacy policy.

Promotional alerts such as "new food nearby" are not included. Apple requires people to opt in to those.
