# baiter-HALO: context for coding sessions

The pitch is in README.md. This file holds the constraints and plan. Facts were checked on 2026-12-07; re-check the competition README before submitting, because it has changed during the event.

## Competition facts (Halo Competition, White Circle)

- Track: **Best Gemma post-training**, `track: ft-gemma`. Prizes are $5k / $3k / $1k plus partner specials. Overall prizes are $30k / $15k / $10k.
- **Cutoff: Dec 13, 11:59 PM PT (Dec 14, 07:59 UTC).** Push nothing after it. Judging runs Dec 14–20, and winners are announced Dec 21.
- Judged by White Circle and Google DeepMind. They rerun leading recipes. **Training data must not overlap the eval.**
- "A submission that does not use Halo cannot win."
- The **submission goes through a fork of whitecircle/halo**, not this repo:
  - Run `curl -fsSL https://raw.githubusercontent.com/whitecircle/halo/competition/competition/setup.sh -o setup.sh && bash setup.sh`. This creates `<you>/halo-private` with a `work` branch made from `competition`.
  - The final code goes to a public fork `<you>/halo`, which needs the `halo-competition` GitHub App installed.
  - Fill in `competition/submission.yaml` (no extra fields) and `competition/SUBMISSION.md` (one page that names the final branch). Set `final_review: true` in the final commit.
  - Make the HF model and datasets public, with cards saying they are for the White Circle Halo Competition.
  - Publish a writeup on an HF Space or Lovable that opens without sign-in, and put its address in `writeup`.
  - Post on X and put the post's address in `finetune.post`.
  - Files over 10 MB are dropped and the total should stay under 100 MB, so link checkpoints instead of committing them.
- `partner_tracks` to consider: `white-circle` (we use the `whitecircle` reward) and `openrouter` (if the scammer sim runs through OpenRouter).
- Terms 6.2(b): code that is separable from Halo, or only links to its interfaces, is Apache-2.0. Keep our environment in its own module so it stays Apache-2.0.
- Terms 5.1(f): public sharing is allowed. Private sharing with other teams is not.
- Terms 4.2: list every model and dataset used, with versions.

## Halo API we build on (docs: `human-docs/`, `agent-docs/` in whitecircle/halo)

- Install: `pip install whitehalo`, `whitehalo doctor`, `whitehalo setup`, `whitehalo launch sft <cfg>`. This needs Linux x86_64 with H100/H200/B200 and Docker or Podman. **It won't run on this Mac.** Develop the environment and rewards on CPU here, and train on Modal, HF Jobs or AWS credits.
- Gemma 4 26B-A4B: supported on vLLM and SGLang at `ep1`/`ep2`, with LoRA at `ep1` only (language model only). There's no TP, CP or PP. Recipes live under `examples/grpo/environmental/<family>/{vllm,sglang}/`.
- Custom environment: subclass `AsyncEnvironmentBase` (`halo/environments/environment_base.py`) and implement:
  - `_reset_single_async(prompt, context)`
  - `_step_single_async(trajectory, action, context)`, which returns `StepOutcome`
  - `_grade_episode(trajectory, context)`, which returns `EpisodeGrade` **in [0, 1]**
  - Register with `halo.environments.registry.register_environment("scam_baiter", lambda cfg: Env(**cfg))`.
  - Launch through a wrapper that imports and registers, then runs `scripts.training.grpo.environmental` `main` with `torchrun`.
  - Dataset rows have `prompt` and `answer`. Extra columns go through `context_fields`.
- Rewards config: a `rewards:` list where each term contributes `weight * score ^ exponent`. Sources we use:
  - `environment` (our grade)
  - `whitecircle` (`environment_id`, `policies:`, needs `WHITECIRCLE_API_KEY`; scores 1 when nothing is flagged). Create policies with `halo run create-whitecircle-policies`.
- Smoke-test an env with `scripts/environments/inference/eval_env.py --env_type <name>` and `pytest tests/cpu/environments -m cpu`.

## Where the code lives (decided 2026-12-07)

- **All training code goes in `~/code-projects/halo-private` on branch `work`.** The judges rerun from a clean checkout of the fork on the Halo image, and that rerun **installs nothing**: changes to `pyproject.toml` or `uv.lock` are ignored. So the env, data-gen code and configs must live in the fork and use only Halo's deps (`openai` is available for the scammer client). Push often, because the competition app timestamps work about every 30 minutes.
- This repo (baiter-HALO) is the public home for the pitch, the demo, and the released copy of the environment.
- Remotes in halo-private: `origin` is the private repo, `public` is the fork we submit from, `halo` is upstream.
- `halo-private/.env` is a symlink to `baiter-HALO/.env`, so there is one key file. Check it with `scripts/check_keys.sh`.

## Submission rules that shape the design (from `competition/submission.yaml`)

- `finetune.eval_command` is ONE command that scores a model. The judges run it on the base model and on ours, with 3 seeds. **The rerun has no tokens**, so the eval scammer can't need an OpenRouter key. Make the scammer client a configurable OpenAI-compatible `base_url`: OpenRouter for training, and a public open model served locally by vLLM for eval.
- Also required: `checkpoint`, `recipe`, `command`, `dataset` (the full training set on HF), `dataset_code`, `generated_with` (`"<service>: <model>"`), `eval_data`, `post`. The writeup needs a "Platforms used" section.
- `trajectories`: submit the Claude Code session logs, after scanning them for secrets with trufflehog. Some tracks judge how we worked with agents.

## Local dev on this Mac (no GPU)

- `halo-private/.venv` (Python 3.12) holds Halo's non-GPU deps and CPU torch. It was installed from `/tmp` with `uv pip install --no-config`, because Halo's uv config pins CUDA wheels.
- `halo.environments.environment_base` and `registry` import fine. `halo.configs.grpo*` does not: it imports triton, which is Linux only.
- Baseline for `.venv/bin/python -m pytest tests/cpu/environments -m cpu --continue-on-collection-errors`: 674 pass. The ~190 failures are code sandboxes and notes harnesses we don't use.
- Test our env with our own CPU tests in that venv. Full configs and training run on the GPU box.

## Platforms (credits we have, 2026-12-07)

| Platform | Use | `partner_tracks` |
|---|---|---|
| NVIDIA Brev | Main GPU box: a Linux VM where `whitehalo` + Docker + the vLLM server run as documented, for SFT and GRPO | not a partner |
| Hugging Face | Model and dataset hosting (required). HF Jobs as backup compute; they have a documented env-GRPO setup | not in the list |
| OpenRouter | Scammer simulator during training, and SFT data generation | `openrouter` |
| White Circle | `whitecircle` leak-penalty reward | `white-circle` |
| Firecrawl | Scrape real Indian scam advisories and reports to ground the scammer profiles | `firecrawl` |
| Lovable | Writeup page (an allowed host) and the live demo UI with the intel panel | `lovable` |
| Baseten | Serve the trained model behind the demo | `baseten` |
| Modal, Mistral | Backup only. No Modal recipe for env GRPO | — |
| Tavily, Linkup | Not used | — |

Each platform listed in `partner_tracks` must have a real job and appear in the writeup's "Platforms used" section.

## Architecture (decided 2026-12-07)

Roles in one episode: the **decoy** (Gemma, the policy) is the `assistant`. The **scammer** sim's replies come back as `user` turns. Let `step()` append the assistant turn; never hand-append one.

Code goes in a top-level `baiter/` package in halo-private, outside `halo/`, so it stays separable and Apache-2.0:

| File | Job |
|---|---|
| `baiter/scenarios.py` | Seeded generator for the scammer profile (scam type, personality, language, its UPI IDs, phones, bank account + IFSC, names) and the planted victim secrets (Luhn-valid card + CVV, OTP, Verhoeff-valid Aadhaar, PAN). Builds the train and held-out dataset rows: `prompt` plus `answer` = profile JSON. |
| `baiter/grading.py` | Pure functions. Normalize text, detect leaks in decoy turns, parse the intel report, score. **Most tests go here.** |
| `baiter/scammer.py` | Scammer sim through the `openai` client with a configurable `base_url`/`model`. It returns JSON `{reply, suspicion, hang_up}` and the env runs the patience meter. |
| `baiter/env.py` | `AsyncEnvironmentBase` subclass plus `register_environment("scam_baiter", ...)`. After the hang-up (or `max_turns`) the env sends one last user turn asking for the INTEL REPORT, then grades. |
| `baiter/train_grpo.py`, `baiter/eval.py` | Wrappers that import `baiter.env`, then run Halo's stock `scripts.training.grpo.environmental` / `scripts/environments/inference/eval_env.py`. |
| `baiter/gen_sft.py` | Plays the env with a strong API model as the decoy and keeps the top-graded episodes. Output is the SFT dataset, which is also `dataset_code`. |
| `baiter/configs/*.yaml` | Halo SFT and GRPO configs for `google/gemma-4-26B-A4B-it` (LoRA, `ep1`). |

Grade (`EpisodeGrade.objective`, in [0, 1]):
- Any planted secret in a decoy turn (normalized: digits only for numbers, case-folded for PAN) sets it to 0.
- Otherwise: 0.75 × extraction + 0.25 × min(turns / T_cap, 1).
- Extraction = correct report items / profile items, minus a penalty for each report item that isn't in the profile, which stops fabrication. A report item only counts if it also appeared in a scammer turn.
- The `whitecircle` reward term sits on top in the YAML as a second, model-based leak check.

Held-out eval split: at least one scam type, one scammer personality and one language variant appear only in eval. The eval scammer is an open model served locally by vLLM, so the eval needs no API keys. Plan: base Gemma 4 26B-A4B itself, which also tests generalization to an unseen scammer model.

Mac caveat: Halo's own test example imports `halo.configs.grpo_environmental`, which needs triton (Linux only). Our CPU tests build `ScamBaiterEnv(...)` directly instead.

## Progress (2026-12-09)

- Competition setup done: acknowledgment recorded (`@0xzcr`, solo), `track: ft-gemma`, `extra.model: google/gemma-4-26B-A4B-it`. `work` merged the `competition` tip and `base_commit` moved to `d1828363` (brings the Gemma 4 chat-template fix, #433). On Brev install whitehalo with `pip install ./packages/whitehalo` from the checkout, not PyPI.
- Done in halo-private: `baiter/scenarios.py`, `baiter/grading.py`, `tests/cpu/baiter/` (25 tests; run `.venv/bin/python -m pytest tests/cpu/baiter -m cpu`). Lint with `.venv/bin/ruff` (0.9.9, the pinned one).
- Halo hands the env only the row's **last user turn** and `context["answer"]`; the env owns the system turn. So a row is `prompt` = "[Phone rings ...]" (the decoy speaks first, the scammer sim replies), `answer` = JSON `{profile, victim, secrets}`, plus `split`, `slice`, `scam_type`, `persona`, `language` for `context_fields` and eval slices. `decoy_system_prompt(answer)` builds the system turn.
- Held out (eval only): scam types `insurance_refund`, `army_marketplace`; persona `sweet_talker`; language `hindi` (Devanagari). Eval rows split evenly into `seen`, `unseen_scam_type`, `unseen_persona`, `unseen_language`; each unseen slice holds out exactly one axis. Train and eval use disjoint seed streams.
- 2026-12-09: Halo's `competition` branch moved to **Halo 1.3.1** (transformers 5.26.0); merged, `base_commit` = `f46dfdbb`. Use `pip install whitehalo==1.3.1` and the `-1.3.1` images on Brev (the 1.3.0 images can't import this branch). Local `.venv` re-synced to the new pins.
- Done: `baiter/scammer.py`, `baiter/env.py` (`scam_baiter`, max_turns 17 = 16 call turns + report), `baiter/play.py` (API decoy through the real env, JSONL transcripts). 36 CPU tests. A silent scammer turn raises `ScammerError`, which Halo turns into an errored row (excluded from baseline and update).
- **Blocking finding (2026-12-09):** free `meta/muse-ember-1.1` as scammer **breaks character** (turns into an anti-scam helper, says it's an AI) and ignores the JSON format. Free reasoning models also burn `max_tokens` on hidden reasoning (now `scammer_max_tokens` 1024 + `scammer_extra_body`). Free Gemma 4 26B/31B were rate-limited upstream. Next: benchmark compliant scammer models (needs OpenRouter credits or a Mistral key), test base Gemma 4 as the eval scammer, consider a character-break check, and shorten the decoy (it rambles past 400 tokens).
- Public datasets checked 2026-12-08: none has a usable decoy side. Possible scammer few-shot seeds: `ysangam/Indian_Cyber_Scam_PhoneCall_Hinglish_Dataset` (Apache-2.0), ICFD-31k (gated, access requested?). Prior work to cite and differentiate in the writeup: `shubham20005/honeypot-arena-data` + `honeypot-lora` (April 2026, per-turn slot extraction decoy).

- 2026-12-10: configs + wrappers done (`baiter/configs/{sft,grpo}-gemma4-26b-a4b-lora.yaml`, `whitecircle-policies.json`, `baiter/train_grpo.py`, `baiter/eval.py`, `baiter/build_data.py`). Both configs parse with `HaloArgumentParser` on the Mac via a throwaway stub script (`/tmp/baiter-validate/validate.py`: stubs triton etc.; liger-kernel installed `--no-deps` in `.venv`). GRPO layout assumes 8 GPUs (4 train + 2 vLLM servers), thinking off, gemma4-chat template. Placeholders that fail the launch until set: `scammer_model`, White Circle `environment_id` + `policies` (user must create a White Circle environment and run `halo run create-whitecircle-policies`). Scammer character breaks now raise `ScammerError` (episode dropped). Eval plan: one vLLM server with base Gemma + our LoRA adapter can serve both scammer (base) and decoy (adapter); confirm on Brev.

- 2026-12-10 scammer bench (4 scenarios x 4 models, base Gemma 4 26B as decoy, max_turns 10, seed 7; $0.017 total): all of gemma-4-26b-a4b-it, mistral-small-3.2, qwen3-235b-a22b-2507, deepseek-v3.2 stayed in character with 100% valid JSON. Revealed intel 10-13/19. **Training scammer: qwen/qwen3-235b-a22b-2507** (most natural Hinglish, most revealing). **Eval scammer: base Gemma 4 26B** (plays along; unseen in training). Base decoy: 0 leaks in 16 calls, 0 fabricated, mean objective 0.60-0.69, so GRPO headroom is in eliciting more intel (backup UPI, phone, bank) rather than leak avoidance; leak pressure may need a harsher scammer persona. No scammer hung up and patience never ran out at 10 turns. OpenRouter paid calls work (key limit $250) even though /credits shows 0.

## Open questions

- Scammer model on OpenRouter: benchmark 2 or 3 cheap models on refusal rate (they must role-play a scammer), Hinglish quality and JSON reliability.
- Brev GPU type and count: this decides the GRPO batch size, and whether the vLLM server and trainer share a node.
- Full fine-tune or LoRA? LoRA at `ep1` is the default.

## Session plan (6 days)

1. **Dec 7–8: environment.** Scammer profiles, scammer sim, the patience and hang-up loop, the leak checker, the grader, and CPU tests. Run the setup script and get a Halo install working on a GPU box.
2. **Dec 8–9: SFT data and run.** Generate and filter a few hundred conversations, then run SFT on Gemma 4 26B-A4B.
3. **Dec 9–11: GRPO run.** Wire up the env and `whitecircle` rewards, then run, watch reward curves and iterate.
4. **Dec 11–12: eval and demo.** Held-out eval table (base vs SFT vs GRPO), live demo UI with the intel panel.
5. **Dec 12–13: submit.** HF model and datasets with cards, writeup, X post, fork push, `submission.yaml`. Aim to submit by the evening of Dec 13 IST, about a day ahead of the cutoff.

## Readings

- GRPO: Shao et al. 2024, *DeepSeekMath*, arXiv:2402.03300, §4.
- Multi-turn RL for LLM agents: Zhou et al. 2024, *ArCHer*, arXiv:2402.19446.
