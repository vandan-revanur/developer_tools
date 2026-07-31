"""Unit tests for example module — replace with real tests."""

from {{cookiecutter.package_name}}.example import hello


def test_hello_returns_greeting() -> None:
    assert hello("world") == "Hello, world!"


def test_hello_with_name() -> None:
    assert hello("Alice") == "Hello, Alice!"

