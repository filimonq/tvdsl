"""проверка предусловий и постусловий примеров на интерпретаторе hw04."""

from itertools import product
from pathlib import Path
import sys


HOMEWORK_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(HOMEWORK_DIR.parent / "hw04" / "src"))

from ir import compile_source
from runtime import execute


INT_MIN = -(2 ** 31)
INT_MAX = 2 ** 31 - 1


def main():
    source = (HOMEWORK_DIR / "examples.funny").read_text(encoding="utf-8")
    compiled = compile_source(source)
    if compiled["errors"]:
        raise ValueError(compiled["errors"])
    program = compiled["ir"]

    values = [INT_MIN, INT_MIN + 1, -100, -1, 0, 1, 2, 100, INT_MAX - 1, INT_MAX]
    add_cases = list(product(values, [-1, 0, 1, 2, 10, 100]))
    add_cases.extend([(INT_MAX - 5, 5), (INT_MAX - 5, 6), (0, 10000)])

    # предикаты используют математические целые python, как контракты funny
    checks = [
        ("maximum", list(product(values, repeat=2)),
         lambda a, b: True,
         lambda r, a, b: r >= a and r >= b and r in (a, b)),
        ("count", [(n,) for n in [-1, *range(101), 1000, 10000]],
         lambda n: n >= 0,
         lambda r, n: r == n),
        ("add", add_cases,
         lambda a, b: b >= 0 and a <= INT_MAX - b,
         lambda r, a, b: r == a + b),
    ]

    for name, cases, precondition, postcondition in checks:
        passed = 0
        skipped = 0
        for arguments in cases:
            if not precondition(*arguments):
                skipped += 1
                continue
            loop_bound = max(0, arguments[-1])
            results = execute(program, name, arguments,
                              max_steps=20 * (loop_bound + 1))
            if len(results) != 1 or not postcondition(results[0], *arguments):
                raise ValueError(f"{name}{arguments}: неверный результат {results}")
            passed += 1
        print(f"{name}: проверено {passed}, вне предусловия {skipped}")
    print("Все проверки постусловий прошли.")


if __name__ == "__main__":
    main()
