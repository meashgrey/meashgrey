# GitHub following snapshot

Snapshot of the accounts followed by `meashgrey`, captured on 2027-01-01 before
the following list was cleared. The initial snapshot contained 761 accounts
(including `huaier007`); after the unfollow pass, only `huaier007` remains
followed. This directory keeps the research snapshot of those accounts.

## Layout

```text
following/<direction>/<github-login>.yaml
```

Each account gets exactly one YAML file. The parent directory is a heuristic
primary direction label; the YAML records the full direction labels, public
profile fields, public links/accounts, and any research matches.

Current direction buckets:

```text
ai
compilers
data
devtools
education
embedded
graphics
mobile
other
scientific
security
systems
web
```

## Data sources

- GitHub user REST profile: name, bio, company, location, blog, public email,
  public repo/follower counts, timestamps.
- GitHub GraphQL `socialAccounts`: X/Twitter, LinkedIn, Bluesky, Mastodon,
  YouTube, Instagram, npm, etc.
- GitHub public non-fork repositories (topics, descriptions, languages) for
  direction classification.
- One-level crawl of public websites listed in GitHub profiles, extracting
  public social links (including Telegram/Discord when present), scholarly
  profiles, ORCID, etc.
- OpenAlex author search for research metadata (institutions, topics,
  selected top papers). Verified entries are manually disambiguated from
  possible same-name authors; candidate entries are explicitly marked
  unverified because name-only matches are noisy.

## Caveats

- `direction.primary` is a keyword/topic heuristic, not a claim about someone's
  current job or formal research field. `direction.labels` lists other strong
  signals.
- `research.status: verified` means the OpenAlex author record was selected with
  name + institution/field disambiguation; papers may still be incomplete
  because the OpenAlex work endpoint was rate-limited for some lookups.
- `research.status: candidate` is a possible same-name author only; do not treat
  it as confirmed without checking the linked OpenAlex record.
- Telegram/Discord links come from public pages/GitHub social fields and may
  include channels, groups, or bots rather than a personal account.
- Only public information was collected.
