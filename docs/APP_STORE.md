# Olive: App Store submission

Checked against Apple's review guidelines on December 24, 2026. Apple changes them, so look again before submitting.

## Do these first (only the account owner can)

- [ ] Apple Developer Program membership is active for team `UBP8JR5HB5`.
- [ ] Supabase: custom SMTP set up, so confirmation emails reach anyone.
- [ ] Supabase: redirect URLs `com.JyotikaMithil.RePlate://auth-callback` and `com.JyotikaMithil.RePlate://reset-password` added.
- [ ] Supabase: run `supabase/reserve_stock.sql` and `supabase/launch_setup.sql`. Both are untested.
- [ ] Supabase: the project won't pause during review.
- [ ] Payments: decide on live Stripe (below).
- [ ] Two demo accounts made, with confirmed emails: one customer, one restaurant with `verified_restaurant = true`.
- [ ] At least one listing whose pickup window is open during review.
- [ ] Legal pages read by a lawyer. Confirm "RePlate, Inc." is the correct legal name.
- [ ] Someone checks the `reports` table every day (Apple expects timely action; the app promises 24 hours).

### Payments

The app has a Stripe **test** key, so a real card is declined. Apple rejects that. Before submitting, switch to live keys (publishable key in `StripeConfig.swift`, secret key only in Supabase secrets), or post only free food.

The server does not yet send money to restaurants. With live keys, payments stay in Olive's Stripe account until payouts are built or done by hand.

## App Store Connect

- **Privacy Policy URL:** https://github.com/RePlate-Surplus-Food/RePlate/blob/main/docs/PRIVACY.md
- **Support URL:** https://github.com/RePlate-Surplus-Food/RePlate/blob/main/docs/SUPPORT.md
- **Screenshots:** iPhone only (the app doesn't target iPad).
- **Export compliance:** already declared in the build (standard HTTPS only).
- **Age rating:** answer yes to user-generated content and messaging. The terms require 18+, so choose 18+.
- **EU:** either complete trader status or leave the EU out of the countries list.

### App Privacy answers

All "linked to you", "app functionality", no tracking: name, email, phone number, physical address, user ID, photos, purchase history, messages, other user content, customer support.

### Review notes (paste, then fill in the passwords there, not in this file)

> Olive lets restaurants post surplus food that customers reserve and collect in person. Food can be browsed without an account ("Browse food first").
> Customer demo: EMAIL / PASSWORD. Restaurant demo: EMAIL / PASSWORD.
> Card payments are for physical food collected from the restaurant, so they use Stripe, not in-app purchase.
> Report and block are on each listing and in each chat. Account deletion: customers Profile > Settings; restaurants Profile.

## Upload

In Xcode: choose "Any iOS Device", Product, Archive, then Distribute App to TestFlight. Test on a real phone before submitting.

## Switched off for now

The AI assistant (`FeatureFlags.aiAssistant` in `Safety.swift`). To turn it on: deploy `supabase/functions/ai-food-assistant`, set the `ANTHROPIC_API_KEY` secret, test it, set the flag to `true`, and add Anthropic and AI questions to the privacy policy and App Privacy answers.
