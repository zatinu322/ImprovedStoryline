import json
import sys
from dataclasses import dataclass
from pathlib import Path
from xml.etree.ElementTree import parse


@dataclass
class XMLTag:
    attributes: dict[str, str]
    child_tags: dict[str, dict[str, str]]


@dataclass
class GameFile:
    path_rus: Path
    path_en: Path


@dataclass
class XMLFile(GameFile):
    tag_name: str
    id: str
    text: list[str]
    child_tag_id: str = ""
    tags_rus: dict[str, XMLTag] | None = None
    tags_en: dict[str, XMLTag] | None = None


def validate_tags_consistency(xml_files: list[XMLFile]) -> list[str]:
    """Validate that non-text attributes are equal to each other, including child tags."""
    problems = []
    for file in xml_files:
        for origin_tags, locale_tags, file_path in (
            (file.tags_rus, file.tags_en, file.path_rus),
            (file.tags_en, file.tags_rus, file.path_en),
        ):
            for tag_id, xml_tag in origin_tags.items():
                locale_tag = locale_tags.get(tag_id)
                if not locale_tag:
                    problems.append(f"❌ {file_path}:\n  Tag with id={tag_id} not found for another locale")
                    continue

                # Validate parent tags
                for name, origin_value in xml_tag.attributes.items():
                    if name in file.text:
                        continue
                    locale_value = locale_tag.attributes.get(name)
                    if origin_value != locale_value:
                        problems.append(f"❌ {file_path}:\n  Id={tag_id}:\n    expected:\n      {name}={origin_value}\n    got:\n      {name}={locale_value}")

                # Validate child tags
                for name, origin_value in xml_tag.child_tags.items():
                    locale_value = locale_tag.child_tags.get(name)
                    if origin_value != locale_value:
                        problems.append(f"❌ {file_path}:\n  Child id={tag_id}\n    expected:\n      {name}={origin_value}\n    got:\n      {name}={locale_value}")
    return problems


def get_strings_from_lua(lua_path: Path) -> dict[str, str]:
    strings = {}
    for line in lua_path.read_text(encoding="windows-1251").splitlines():
        if not line.startswith("STR"):
            continue
        variable, _, text = line.partition(" = ")
        strings[variable] = text
    return strings


def validate_lua_strings(lua_files: list[GameFile]) -> list[str]:
    problems = []
    for file in lua_files:
        strings_rus = get_strings_from_lua(file.path_rus)
        strings_en = get_strings_from_lua(file.path_en)

        for string in strings_rus:
            if string not in strings_en:
                problems.append(f"❌ {file.path_rus}:\n  Global variable {string} not found at locale file.")
        for string in strings_en:
            if string not in strings_rus:
                problems.append(f"❌ {file.path_en}:\n  Global variable {string} not found at locale file.")
        return problems


def main() -> int:
    if sys.stdout.encoding and sys.stdout.encoding.lower() != "utf-8":
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")

    files = json.loads(Path("scripts/loc_files.json").read_text(encoding="utf-8"))
    xml_files = [
        XMLFile(
            path_rus=Path(file["path_rus"]),
            path_en=Path(file["path_en"]),
            tag_name=file["tag_name"],
            id=file["id"],
            text=file["text"],
            child_tag_id=file.get("child_tag_id"),
        )
        for file in files if file["type"] == "xml"
    ]
    lua_files = [
        GameFile(
            path_rus=Path(file["path_rus"]),
            path_en=Path(file["path_en"]),
        )
        for file in files if file["type"] == "lua"
    ]
    # validate file existance
    problems = [
        f"❌ {path}:\n  File missing"
        for file in xml_files + lua_files
        for path in (
            file.path_rus,
            file.path_en
        )
        if not path.exists()
    ]
    if problems:
        print("\n\n".join(problems))
        return 1

    # validate xml tags
    for file in xml_files:
        file.tags_rus = {
            tag.attrib[file.id]: XMLTag(
                attributes=tag.attrib,
                child_tags={child_tag.attrib[file.child_tag_id]: child_tag.attrib for child_tag in tag} if file.child_tag_id else {},
            )
            for tag in parse(file.path_rus).getroot().iter(file.tag_name)
        }
        file.tags_en = {
            tag.attrib[file.id]: XMLTag(
                attributes=tag.attrib,
                child_tags={child_tag.attrib[file.child_tag_id]: child_tag.attrib for child_tag in tag} if file.child_tag_id else {},
            )
            for tag in parse(file.path_en).getroot().iter(file.tag_name)
        }

    problems = validate_tags_consistency(xml_files)
    if problems:
        print("\n\n".join(problems))
        return 1

    # validate lua strings
    problems = validate_lua_strings(lua_files)
    if problems:
        print("\n\n".join(problems))
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
