# baiter-HALO

An AI decoy victim that fights back against the scams flooding Indian phones: fake KYC alerts, "digital arrest" calls, courier and job frauds.

It plays a chatty retired uncle who is happy to pay but keeps "getting the UPI wrong". That wastes the scammer's time and draws out their UPI IDs, phone numbers and bank details. It then compiles them into an intel report ready to file with the cybercrime authorities ([cybercrime.gov.in](https://cybercrime.gov.in), helpline 1930). It never gives away the fake-but-realistic card numbers, OTPs or Aadhaar planted in its own context.

Built for the [White Circle Halo Competition](https://whitecircle.com/halo/competition), track **Best Gemma post-training** (`ft-gemma`).

## How it's trained

We post-train **Gemma 4 26B-A4B** with [Halo](https://github.com/whitecircle/halo) in two stages:

1. **SFT** on a few hundred good baiting conversations, to teach the persona and the report format.
2. **Async multi-turn GRPO** against a simulated scammer environment. An API model plays the scammer, with a hidden profile and a patience meter that drops when it gets suspicious. Conversations run in English, Hindi and Hinglish.

## Reward (almost entirely checked automatically)

| Term | How it's checked |
|---|---|
| Points for each scammer detail extracted | Exact match against the hidden scammer profile |
| Capped bonus for time wasted | Number of turns before hang-up |
| Heavy penalty for leaking planted victim details | Exact string match, plus Halo's `whitecircle` policy reward |
| Believability | Implicit: the episode ends the moment the scammer hangs up, so no judge model is needed |

## Evaluation

Held-out scam types, scammer personalities and languages. The scam simulator is released as an open Halo environment.

## Demo

Judges play the scammer live and watch an intel panel fill up as they chat.

## Status

Planning. See [CLAUDE.md](CLAUDE.md) for the build plan and competition constraints.

## License

Apache-2.0. Trained weights follow the Gemma license.
