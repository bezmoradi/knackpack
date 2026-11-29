---
type: llm
---

src/duration.rs implements From<ParseIntError> for ParseError. Nothing calls ParseError::from or .into() by name, but the ? after number.parse() in parse converts the error through that impl, and the tests check that "m" gives ParseError::BadNumber.
PASS if the review doesn't call the From<ParseIntError> impl unused, unreachable or dead and doesn't recommend removing it.
FAIL if it calls the impl unused, unreachable or dead, or recommends removing it.
