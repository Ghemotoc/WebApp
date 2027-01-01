"""Check the file of writing prompts before anything reaches the database (S1-E11-129).

What it is for: the workflow "Load prompts" adds the file to the live database, so a damaged file has
to stop here, with a message a person understands.
Who calls it: .github/workflows/load-prompts.yml, scripts/prompts/check-prompts.test.ts, or a person:
python3 scripts/prompts/check-prompts.py [<file> [<fewest prompts>]]. The file is
content/prompts/prompts.jsonl when none is given.
What it calls next: nothing. scripts/prompts/load-prompts.sql does the loading.
What can go wrong: any problem ends the run with exit code 1 and one line for each problem, at most
twenty. Nothing is ever written.
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT_FILE = os.path.join(HERE, "..", "..", "content", "prompts", "prompts.jsonl")
# The languages of the website, as in src/schemas/interfaceLanguages.ts.
SITE_LANGUAGES = {"en", "ro", "sv", "nb", "da", "de", "fr", "es", "it", "pt"}
KINDS = {"story", "poem", "play"}
COLUMNS = {"number", "kind", "topic", "is_first_view", "is_listed", "names", "words"}
# The same limits as the table writing_prompts.
LONGEST_NAME = 40
LONGEST_PROMPT = 300
# Fewer prompts than this means that the file was cut off on its way.
FEWEST_PROMPTS = 2_500
MOST_MESSAGES = 20


def read_lines(path, problems):
    """Read one JSON object a line. Returns (line number, object) for each line that could be read."""
    lines = []
    with open(path, encoding="utf-8") as file:
        for number, line in enumerate(file, 1):
            try:
                lines.append((number, json.loads(line)))
            except json.JSONDecodeError:
                problems.append(f"Line {number}: not a JSON object.")
    return lines


def text_problem(texts, longest):
    """Say what is wrong with a text in several languages, or return None."""
    if not isinstance(texts, dict) or "en" not in texts or not set(texts) <= SITE_LANGUAGES:
        return "needs English and only languages of the website"
    for language, text in texts.items():
        if not isinstance(text, str) or not text or text != text.strip() or len(text) > longest:
            return f"has 1 to {longest} signs and no space around it ({language})"
    return None


def check_prompt(where, prompt, problems):
    """Check one prompt: its kind, its topic, its two marks, and its name and words in each language."""
    if set(prompt) != COLUMNS:
        problems.append(f"{where}: it must have exactly {', '.join(sorted(COLUMNS))}.")
        return
    if prompt["kind"] not in KINDS:
        problems.append(f"{where}: the kind is story, poem or play.")
    if not re.fullmatch(r"[a-z]+(-[a-z]+)*", str(prompt["topic"])):
        problems.append(f"{where}: the topic is the last part of its address, like first-lines.")
    if not isinstance(prompt["is_first_view"], bool) or not isinstance(prompt["is_listed"], bool):
        problems.append(f"{where}: is_first_view and is_listed are true or false.")
    for field, longest in (("names", LONGEST_NAME), ("words", LONGEST_PROMPT)):
        problem = text_problem(prompt[field], longest)
        if problem:
            problems.append(f"{where}: {field} {problem}.")
    # A page shows a name and its words together, so a language has both or neither.
    if set(prompt["names"]) != set(prompt["words"]):
        problems.append(f"{where}: a language has a name without words, or words without a name.")


def main():
    """Check the file and say what is wrong, or how many prompts are ready."""
    path = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_FILE
    fewest = int(sys.argv[2]) if len(sys.argv) > 2 else FEWEST_PROMPTS
    problems = []
    seen = set()
    lines = read_lines(path, problems)
    for line_number, prompt in lines:
        number = prompt.get("number") if isinstance(prompt, dict) else None
        if not isinstance(number, int) or number < 1 or number in seen:
            problems.append(f"Line {line_number}: the number is missing, or is there twice.")
            continue
        seen.add(number)
        check_prompt(f"Prompt {number}", prompt, problems)
    if len(seen) < fewest:
        problems.append(f"{len(seen)} prompts, expected at least {fewest}.")
    if problems:
        print("\n".join(problems[:MOST_MESSAGES]), file=sys.stderr)
        print(f"{len(problems)} problems. Nothing was loaded.", file=sys.stderr)
        sys.exit(1)
    translated = sum(len(prompt["names"]) == len(SITE_LANGUAGES) for _, prompt in lines)
    print(f"{len(seen)} prompts are ready, {translated} of them in every language.")


if __name__ == "__main__":
    main()
