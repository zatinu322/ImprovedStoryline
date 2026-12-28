import sys
from pathlib import Path
from typing import Literal, Self
from xml.etree.ElementTree import parse

import yaml
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

MERGE_TAGS = {"_Action", "_ParentXPath", "_SelectorKeys"}


class XMLTag(BaseModel):
    id: str
    attributes: dict[str, str]


class GameFile(BaseModel):
    path_rus: Path
    path_en: Path

    type: Literal["xml", "lua"]

    tag_name: str = ""
    tag_id: str = ""
    tag_text: set[str] = Field(default_factory=set)

    merge_mode: Literal["add", "modify"] | None = None

    tags_rus: dict[str, dict[str, str]] = Field(default_factory=dict)
    tags_en: dict[str, dict[str, str]] = Field(default_factory=dict)
        
    exclude_tag_ids: set[str] = Field(default_factory=set)
    extra_tags_allowed: set[str] = Field(default_factory=set)
    extra_add_attributes_allowed: set[str] = Field(default_factory=set)
    
    model_config = ConfigDict(
        validate_default=True,
        extra="forbid",
    )

    @field_validator("path_rus", "path_en", mode="after")
    def validate_paths(cls, value: Path) -> Path:
        if not value.exists():
            raise ValueError(f"File {value.resolve()} does not exists.")
        if not value.is_file():
            raise ValueError(f"{value.resolve()} is not file.")
    
        return value

    @model_validator(mode="after")
    def validate_file_type(self) -> Self:
        if self.type == "lua":
            return self

        if not self.path_en.name.startswith("_"):
            raise ValueError(f"Localisation file {self.path_en.resolve()} should be merge command.")

        if not all([
            self.tag_name,
            self.tag_id,
            self.tag_text,
        ]):
            raise ValueError(
                "All of this fields should be present for xml type: "
                f"{self.tag_name=}, {self.tag_id=}, {self.tag_text=}",
            )

        self.tags_rus = {
            tag.attrib[self.tag_id]: tag.attrib
            for tag in parse(self.path_rus).getroot().iter(self.tag_name)
        }

        self.tags_en = {
            tag.attrib[self.tag_id]: tag.attrib
            for tag in parse(self.path_en).getroot().iter(self.tag_name)
        }

        return self


def validate_tags_consistency(xml_files: list[GameFile]) -> list[str]:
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


def validate_lua_strings(lua_file: GameFile, problems: list[str]) -> None:
    strings_rus = get_strings_from_lua(lua_file.path_rus)
    strings_en = get_strings_from_lua(lua_file.path_en)

    for string in strings_rus:
        if string not in strings_en:
            problems.append(f"❌ {lua_file.path_rus}:\n  Global variable {string} not found at locale file.")
    for string in strings_en:
        if string not in strings_rus:
            problems.append(f"❌ {lua_file.path_en}:\n  Global variable {string} not found at locale file.")


def main() -> int:
    if sys.stdout.encoding and sys.stdout.encoding.lower() != "utf-8":
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        sys.stderr.reconfigure(encoding="utf-8", errors="replace")

    settings = yaml.safe_load(Path("scripts/loc_files.yaml").read_text(encoding="utf-8"))
    game_files = [GameFile.model_validate(file) for file in settings]

    problems = []
    for file in game_files:
        if file.type == "lua":
            validate_lua_strings(file, problems)
            continue

        current_problems = []
        source_tag_ids = set(file.tags_rus)
        locale_tag_ids = set(file.tags_en)
        missing_tag_ids = {tag_id for tag_id in (source_tag_ids - locale_tag_ids) if tag_id not in file.exclude_tag_ids}
        extra_tag_ids = locale_tag_ids - source_tag_ids

        for tag_id in missing_tag_ids:
            # теги в modify могут менять только технические поля, тогда локализация не нужна.
            if file.tags_rus[tag_id].get("_Action", "") != "Modify":
                current_problems.append(f"❌ {file.tag_name}@{tag_id}: missing for {file.path_en.resolve()}.")

        for tag_id in extra_tag_ids:
            if tag_id not in file.extra_tags_allowed:
                current_problems.append(f"❌ {file.tag_name}@{tag_id}: extra for {file.path_rus.resolve()}.")

        if current_problems:
            problems.extend(current_problems)
            continue

        for tag_id, attribs in file.tags_rus.items():
            if tag_id in file.exclude_tag_ids:
                continue

            source_attrib_ids = set(attribs)
            locale_attrib_ids = {*file.tags_en.get(tag_id, set())}
            merge_tags = {attr for attr in attribs if attr.startswith("_")}
            expected_locale_attrib_ids = {file.tag_id, *file.tag_text, *merge_tags}

            if file.path_rus.name.startswith("_"):
                match attribs["_Action"]:
                    case "Add":
                        merge_action = file.tags_en[tag_id]["_Action"]
                        
                        match merge_action:
                            case "Modify":
                                if source_attrib_ids == expected_locale_attrib_ids:
                                    problems.append(f"❌ {file.tag_name}@{tag_id}: Invalid {merge_action=} for {file.path_en.resolve()}.")
                                for attrib_id in locale_attrib_ids:
                                    if attrib_id not in expected_locale_attrib_ids:
                                        problems.append(f"❌ {file.tag_name}@{tag_id}: Extra {attrib_id=} for {file.path_en.resolve()}.")

                                for attrib_id in expected_locale_attrib_ids:
                                    if attrib_id not in locale_attrib_ids:
                                        problems.append(f"❌ {file.tag_name}@{tag_id}: Missing {attrib_id=} for {file.path_en.resolve()}.")
                            case "Add":
                                expected_locale_attrib_ids.update(file.extra_add_attributes_allowed)
                                if source_attrib_ids != expected_locale_attrib_ids:
                                    problems.append(f"❌ {file.tag_name}@{tag_id}: Invalid {merge_action=} for {file.path_en.resolve()}.")
                                for attrib_id, attrib_value in attribs.items():
                                    if attrib_id not in file.tags_en[tag_id]:
                                        problems.append(f"❌ {file.tag_name}@{tag_id}: Missing {attrib_id=} for {file.path_en.resolve()}.")
                                    if attrib_id in file.tag_text:
                                        continue
                                    if attrib_value != file.tags_en[tag_id][attrib_id]:
                                        problems.append(f"❌ {file.tag_name}@{tag_id}: Non-equal {attrib_id=} for {file.path_en.resolve()}.")
                                for attrib_id, attrib_value in file.tags_en[tag_id].items():
                                    if attrib_id not in file.tags_en[tag_id]:
                                        problems.append(f"❌ {file.tag_name}@{tag_id}: Extra {attrib_id=} for {file.path_en.resolve()}.")
                            case _:
                                problems.append(f"❌ {file.tag_name}@{tag_id}: Invalid {merge_action=} for {file.path_en.resolve()}.")

                    case "Modify":
                        if not source_attrib_ids.intersection(file.tag_text):
                            if tag_id in file.tags_en:
                                problems.append(f"❌ {file.tag_name}@{tag_id}: Unnecessary {tag_id=} for {file.path_en.resolve()}.")
                            continue

                        for attrib_id in locale_attrib_ids:
                            if attrib_id not in expected_locale_attrib_ids:
                                problems.append(f"❌ {file.tag_name}@{tag_id}: Extra {attrib_id=} for {file.path_en.resolve()}.")

                        for attrib_id in expected_locale_attrib_ids:
                            if attrib_id not in locale_attrib_ids:
                                problems.append(f"❌ {file.tag_name}@{tag_id}: Missing {attrib_id=} for {file.path_en.resolve()}.")
                continue

            if file.tags_en[tag_id]["_Action"] != "Modify":
                problems.append(f"❌ {file.tag_name}@{tag_id}: Invalid merge_action={file.tags_en[tag_id]["_Action"]} for {file.path_en.resolve()}.")

            for attrib_id in locale_attrib_ids:
                if attrib_id not in expected_locale_attrib_ids and not attrib_id.startswith("_"):
                    problems.append(f"❌ {file.tag_name}@{tag_id}: Extra {attrib_id=} for {file.path_en.resolve()}.")
                
            for attrib_id in expected_locale_attrib_ids:
                if attrib_id not in locale_attrib_ids and not(attrib_id == "fullDiz" and "briefDiz" in locale_attrib_ids):
                    problems.append(f"❌ {file.tag_name}@{tag_id}: Missing {attrib_id=} for {file.path_en.resolve()}.")

    if problems:
        print("\n\n".join(problems))
        return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
