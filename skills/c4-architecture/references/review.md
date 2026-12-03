# Independent review

A reviewer who did not write the document reads it without your assumptions. Several reviewers of
different models find different things, and what only one of them finds is often what matters most.

## When

- When the human asks.
- Before you present a whole document you drafted on your own.
- Again after a round of changes only if the changes were large. Small fixes from a review do not
  need a second review.

Not per section while you and the human are working through a document together: they are the
reviewer then.

Two to four reviewers is the useful range, of different models where you can start them. Run them
at the same time, each alone: a reviewer who sees another's findings stops looking for its own.
One reviewer is still worth having. If you cannot start any, say so when you present the document
and offer the brief for the human to run; do not review your own work and call it independent.

## The brief

A reviewer knows only what the brief says. Write it as a file in a folder git ignores (a scratch
folder of the repository if it has one, otherwise a temporary one), so it can be reused and the
human can see what was asked. It has these parts:

```markdown
You are an independent reviewer of architecture documents. Read-only: do not edit, create, stage
or commit any file, and do not start other agents. Your final message is your review.

Repository checkout: <path>. The work under review is <committed on branch X | uncommitted>.

## What the system is
Three or four sentences. Say that the architecture is designed from required behaviour, not from
the current code, so differences from the code are not findings.

## Read first, in full
The inputs, the project's documentation rules, every level above the documents under review, the
documents at the same level that share elements with them, and, when one exists, an agreed
document of the same kind as a model of style.

## Under review
The files, and for a changed file which parts are new.

## Fixed; do not argue these again
What the human or an agreed level already decided. "Report one only if it contradicts the inputs
or cannot work, and then say exactly where."

## Deliberate choices I want challenged
Numbered. The places where you chose between alternatives and are least sure.

## What to look for
1. Things that cannot work or are unsafe as written.
2. Contradictions: with the inputs, with higher levels, between documents, between a diagram and
   its table.
3. Gaps: a responsibility no element has, a relationship a flow needs but no table lists.
4. Over-engineering: anything that adds no protection or value and could be removed.
5. Breaches of the documentation rules, and wording a reader would misread.
Do not report style preferences, or things the documents say are still to come.

## Output
At most <10 to 15> findings, most important first. For each: file and line, what is wrong, why it
matters (name the goal or constraint), the smallest change that fixes it, and "must fix", "should
fix" or "consider". Then one line per deliberate choice: holds, or does not and why. If a part is
sound, say so rather than inventing findings.
```

Three parts are there for reasons that are easy to miss:

- **Asking for over-engineering** matters because reviewers otherwise only ever add: more checks,
  more fields, more states.
- **A cap and a ranking** force them to choose. Thirty unranked findings are worse than ten ranked.
- Give them the documents, **not your conclusions**. A reviewer told what you think confirms it.

A reviewer that works in a separate checkout does not see uncommitted work. Start it in yours.

## Handling what comes back

1. **Check every finding against the documents yourself** before acting on it. Reviewers are
   sometimes confidently wrong: they misread a table, miss a sentence two sections down, or cite a
   rule that is not there. Where a finding rests on a fact you can test (a tool's behaviour, an
   operating system detail), test it.
2. **Sort each one**: agree, agree in part, or decline. A finding can be right about the problem
   and wrong about the fix; take the problem and choose the smallest fix yourself.
3. **Weigh additions against the inputs.** Most findings ask for one more check or field. Add it
   only if it protects something the goals name and nothing simpler does.
4. **Apply or propose**, depending on whose text it is:
   - Your own draft: apply what you agree with.
   - Text the human has agreed, at this level or above: write the change as a proposal with your
     recommendation, and wait.
5. **Report to the human**: what the reviewers found sound, what you changed, what you propose,
   and what you declined with the reason for each. Declined findings matter as much as accepted
   ones; the human may disagree with your call.
6. When reviewers disagree with each other, check the documents first: often one of them is simply
   wrong. What remains is a design choice, and that goes to the human with both positions and your
   recommendation.
