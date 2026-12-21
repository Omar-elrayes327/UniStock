from decimal import Decimal, InvalidOperation
from typing import Iterable


class ValidationError(ValueError):
    """Raised when CLI or service input fails validation."""


def validate_non_empty(value: str, field_name: str) -> str:
    cleaned = value.strip()
    if not cleaned:
        raise ValidationError(f"{field_name} cannot be empty.")
    return cleaned


def validate_positive_int(value: str, field_name: str) -> int:
    try:
        parsed = int(value.strip())
    except ValueError as exc:
        raise ValidationError(f"{field_name} must be an integer.") from exc
    if parsed <= 0:
        raise ValidationError(f"{field_name} must be greater than 0.")
    return parsed


def validate_positive_decimal(value: str, field_name: str) -> Decimal:
    try:
        parsed = Decimal(value.strip())
    except (InvalidOperation, ValueError) as exc:
        raise ValidationError(f"{field_name} must be a valid number.") from exc
    if parsed <= 0:
        raise ValidationError(f"{field_name} must be greater than 0.")
    return parsed


def validate_choice(value: str, allowed: Iterable[str], field_name: str) -> str:
    cleaned = value.strip()
    allowed_list = list(allowed)
    if cleaned not in allowed_list:
        raise ValidationError(f"{field_name} must be one of: {', '.join(allowed_list)}")
    return cleaned
