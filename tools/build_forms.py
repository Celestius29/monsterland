"""Sculpts the later forms of the creature families. Each element has a module in forms/.

Run: python tools/build_forms.py [names or elements]
"""
import sys

from build_creatures import build_all
from forms import astral, ember, frost, gale, tempest, terra, tide, umbral, verdant

ELEMENTS = {module.__name__.split(".")[-1]: module.FORMS for module in (ember, verdant, tide, gale, terra, frost, tempest, umbral, astral)}
ALL = {form.__name__: form for forms in ELEMENTS.values() for form in forms}


def run(name):
    return ALL[name](0)


if __name__ == "__main__":
    wanted = [form.__name__ for name in sys.argv[1:] if name in ELEMENTS for form in ELEMENTS[name]]
    build_all(run, wanted + [name for name in sys.argv[1:] if name not in ELEMENTS] or list(ALL))
