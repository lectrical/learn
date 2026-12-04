# Further learning — design

**Why:** after answering, the learner should first see why the answer is right
or wrong, tied to the exact regulation (for BS 7671), and then be able to go
further with videos and websites the author picked for that question.

The BS 7671 PDF stays with the author as a source for writing questions,
references and explanations. It is never shared or put in the app, and the
public banks hold the author's own words, not the IET's text.

## Goals

- Each question can carry a list of **further learning** links.
- After answering: "Well done" / "Not quite", then the reference (the reg),
  then the explanation, then **Further learning (n)**, closed until tapped.
- The Author editor can add, move and remove links; the phone preview shows them.

## Non-goals

The PDF in the app; a note on each wrong answer (one explanation per question
is enough); links attached to topics; videos played inside the app; links in
the CSV import.

## Constraints

- Only one person uses the app while it's developed: no need to keep older
  app versions or old sessions working with the new field.
- Links in a public bank open on phones: only `https`, no user name or password
  in the address, checked when the bank is read and again before opening.
- One new plugin, `url_launcher` (Android, iOS and Windows).

## Approaches

1. **A list of links in each question (chosen).** Shown apart from the
   explanation, closed until tapped, an icon per type, checked when written.
2. Links typed into the explanation's Markdown: cheapest, but they can't be
   kept apart, closed or checked.
3. Links attached to topics in `bank.yaml`: less typing when one video covers
   many questions, but less specific. Could be added on top of 1 later.

## The format

```yaml
further:
  - type: video        # video or website
    title: Disconnection times explained
    url: https://www.youtube.com/watch?v=...
```

- Types are one list in `bank_format`; a new type (podcast, document) is one
  entry there plus its icon and wording in the app.
- Problems reported: unknown type, empty title, empty address, an address that
  isn't https, an address with a user name or password in it.
- The banks repo's schema and AGENTS.md learn the field (a separate change there).

## Decided along the way

- Links are saved in each session's copy of the question, like the explanation.
- Each link shows its icon, title and the website's name (e.g. youtube.com).
- Tapping opens it outside the app (the YouTube app or the browser).

## Left to the builder

Widget layout details, the editor's controls for moving links, the wording of
problems, and how the opening of links is replaced in tests.
