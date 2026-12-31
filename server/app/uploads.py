import datetime

from pydantic import BaseModel

from app.models import Prayer
from app.timetables import DayTimes

PRAYER_ORDER = list(Prayer)
REQUIRED_PRAYERS = [prayer for prayer in Prayer if prayer is not Prayer.SUNRISE]
FRIDAY = 4


class TimeIn(BaseModel):
    begins: datetime.time
    jamaat: datetime.time | None = None
    khutbah: datetime.time | None = None


class DayIn(BaseModel):
    date: datetime.date
    times: dict[Prayer, TimeIn]


class TimetableIn(BaseModel):
    days: list[DayIn]


def problems_with(timetable: TimetableIn) -> list[str]:
    if not timetable.days:
        return ["The timetable has no days."]

    problems = []
    dates = [day.date for day in timetable.days]
    for date in sorted({date for date in dates if dates.count(date) > 1}):
        problems.append(f"{date} appears more than once.")

    unique_dates = sorted(set(dates))
    for earlier, later in zip(unique_dates, unique_dates[1:]):
        if (later - earlier).days > 1:
            problems.append(f"Days are missing between {earlier} and {later}.")

    for day in timetable.days:
        problems.extend(problems_on(day))
    return problems


def problems_on(day: DayIn) -> list[str]:
    problems = [
        f"{day.date}: {prayer.value} is missing."
        for prayer in REQUIRED_PRAYERS
        if prayer not in day.times
    ]

    ordered = [prayer for prayer in PRAYER_ORDER if prayer in day.times]
    for earlier, later in zip(ordered, ordered[1:]):
        if day.times[earlier].begins >= day.times[later].begins:
            problems.append(
                f"{day.date}: {later.value} begins before or with {earlier.value}."
            )

    for prayer, time in day.times.items():
        if time.jamaat is not None and time.jamaat < time.begins:
            problems.append(f"{day.date}: {prayer.value} jamaat is before it begins.")
        if time.khutbah is not None and prayer is not Prayer.DHUHR:
            problems.append(f"{day.date}: {prayer.value} can't have a khutbah.")
    return problems + khutbah_problems_on(day)


def khutbah_problems_on(day: DayIn) -> list[str]:
    dhuhr = day.times.get(Prayer.DHUHR)
    if dhuhr is None or dhuhr.khutbah is None:
        return []

    problems = []
    if day.date.weekday() != FRIDAY:
        problems.append(f"{day.date}: only a Friday can have a khutbah.")
    if dhuhr.khutbah < dhuhr.begins:
        problems.append(f"{day.date}: khutbah is before dhuhr begins.")
    asr = day.times.get(Prayer.ASR)
    if asr is not None and dhuhr.khutbah >= asr.begins:
        problems.append(f"{day.date}: khutbah is after or with asr.")
    return problems


def as_day_times(timetable: TimetableIn) -> dict[datetime.date, DayTimes]:
    return {
        day.date: {
            prayer: (time.begins, time.jamaat) for prayer, time in day.times.items()
        }
        for day in timetable.days
    }


def khutbahs_in(timetable: TimetableIn) -> dict[datetime.date, datetime.time]:
    return {
        day.date: day.times[Prayer.DHUHR].khutbah
        for day in timetable.days
        if day.times[Prayer.DHUHR].khutbah is not None
    }
