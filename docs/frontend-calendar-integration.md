# Calendar & Holiday Module — Frontend Integration

## Overview

One unified calendar API replaces the need to call attendance, leaves, and holidays separately. Every employee sees the same calendar — read-only for holidays/weekly offs, interactive for their own data.

## APIs

### 1. Monthly Calendar (Main API — one call for the full month)

```
GET /calendar/monthly?year=2026&month=4
```

No special permissions needed — just an authenticated user with an employee record.

**Response:**
```json
{
  "year": 2026,
  "month": 4,
  "shift": {
    "name": "General Shift",
    "start_time": "09:30",
    "end_time": "18:30",
    "grace_minutes": 15,
    "weekly_offs": ["saturday", "sunday"]
  },
  "summary": {
    "total_days": 30,
    "working_days": 22,
    "present": 18,
    "absent": 2,
    "on_leave": 1,
    "holidays": 1,
    "weekly_offs": 8,
    "half_days": 0,
    "late": 3
  },
  "days": [
    {
      "date": "2026-04-01",
      "day_name": "wednesday",
      "day_of_week": 3,
      "type": "present",
      "clock_in": "2026-04-01T09:25:00Z",
      "clock_out": "2026-04-01T18:35:00Z",
      "total_hours": 9.17,
      "is_late": false,
      "late_minutes": 0,
      "actions": []
    },
    {
      "date": "2026-04-03",
      "day_name": "friday",
      "day_of_week": 5,
      "type": "holiday",
      "label": "Good Friday",
      "holiday_type": "optional",
      "is_half_day": false,
      "actions": []
    },
    {
      "date": "2026-04-04",
      "day_name": "saturday",
      "day_of_week": 6,
      "type": "weekly_off",
      "label": "Weekly Off",
      "actions": []
    },
    {
      "date": "2026-04-10",
      "day_name": "friday",
      "day_of_week": 5,
      "type": "on_leave",
      "label": "Casual Leave",
      "leave_type_code": "CL",
      "color_code": "#3B82F6",
      "half": null,
      "actions": []
    },
    {
      "date": "2026-04-14",
      "day_name": "tuesday",
      "day_of_week": 2,
      "type": "absent",
      "label": "No Record",
      "actions": ["regularize"]
    },
    {
      "date": "2026-04-20",
      "day_name": "monday",
      "day_of_week": 1,
      "type": "future",
      "label": null,
      "actions": ["apply_leave"]
    }
  ]
}
```

### Day Types

| `type` | Color | Meaning |
|--------|-------|---------|
| `present` | Green | Clocked in and out, full day |
| `half_day` | Orange | Below full_day_hours threshold |
| `absent` | Red | Working day with no record |
| `on_leave` | Blue (from `color_code`) | Approved leave |
| `holiday` | Yellow/Gold | Company holiday |
| `weekly_off` | Gray | Saturday/Sunday or shift weekly off |
| `regularized` | Green (with badge) | Corrected via regularization |
| `future` | Default/White | Date hasn't arrived yet |

### Day Actions

Each day has an `actions[]` array telling the frontend which buttons to show:

| Action | When it appears | What to do on click |
|--------|----------------|-------------------|
| `apply_leave` | Future working day with no leave | Open leave request form, pre-fill this date |
| `regularize` | Past day that is absent or late | Open regularization form for this date |
| `clock_in` | Today, not yet clocked in | Call `POST /attendance/clock_in` |
| `clock_out` | Today, clocked in but not out | Call `POST /attendance/clock_out` |

---

### 2. Holidays for Year (list view)

```
GET /calendar/holidays?year=2026
```

**Response:**
```json
{
  "year": 2026,
  "holidays": [
    { "id": "uuid", "name": "Republic Day", "date": "2026-01-26", "holiday_type": "mandatory", "is_half_day": false, "description": null },
    { "id": "uuid", "name": "Good Friday", "date": "2026-04-03", "holiday_type": "optional", "is_half_day": false, "description": null }
  ]
}
```

Filtered by employee's location. If employee is in Bengaluru, they see Bengaluru holidays + global holidays.

---

### 3. Upcoming Holidays (dashboard widget)

```
GET /calendar/upcoming?limit=5
```

**Response:**
```json
{
  "holidays": [
    { "id": "uuid", "name": "May Day", "date": "2026-05-01", "holiday_type": "mandatory", "is_half_day": false, "days_away": 16 },
    { "id": "uuid", "name": "Independence Day", "date": "2026-08-15", "holiday_type": "mandatory", "is_half_day": false, "days_away": 122 }
  ]
}
```

---

## Frontend Implementation

### Calendar Page (`/calendar` or embedded in `/attendance`)

**Layout:**

```
┌─────────────────────────────────────────────────────┐
│  ◄ March 2026          April 2026         May 2026 ►│
├─────────────────────────────────────────────────────┤
│  Shift: General Shift (09:30 - 18:30)               │
│  Weekly Off: Saturday, Sunday                        │
├─────────────────────────────────────────────────────┤
│  Mon   Tue   Wed   Thu   Fri   Sat   Sun            │
│                 1     2     3     4     5            │
│              [grn] [grn] [yel] [gry] [gry]          │
│                                                     │
│   6     7     8     9    10    11    12             │
│ [grn] [grn] [grn] [grn] [grn] [gry] [gry]          │
│                                                     │
│  13    14    15    16    17    18    19             │
│ [grn] [red] [   ] [   ] [   ] [gry] [gry]          │
│              ↑today                                  │
│  20    21    22    23    24    25    26             │
│ [blu] [blu] [   ] [   ] [   ] [gry] [gry]          │
│ CL    CL                                            │
│  27    28    29    30                                │
│ [   ] [   ] [   ] [   ]                             │
├─────────────────────────────────────────────────────┤
│  Summary:                                           │
│  Present: 8  Absent: 2  On Leave: 2  Late: 1       │
│  Holidays: 1  Weekly Off: 8  Working Days: 22       │
└─────────────────────────────────────────────────────┘
```

**Color coding:**
- Green cell = present/regularized
- Red cell = absent
- Blue cell = on leave (use `color_code` from leave type)
- Yellow/Gold cell = holiday
- Gray cell = weekly off
- White cell = future
- Orange cell = half day
- Green with yellow dot = present but late

**Click interactions:**

| Click on | What happens |
|----------|-------------|
| Holiday cell | Show tooltip: holiday name, type (mandatory/optional) |
| Present cell | Show tooltip: clock in time, clock out time, total hours, late badge if applicable |
| Absent cell | Show tooltip: "No Record" + "Request Regularization" button |
| Leave cell | Show tooltip: leave type name, duration. Link to leave request detail |
| Future working day | Show "Apply Leave" button in tooltip |
| Today (no clock in) | Show "Clock In" button — calls `POST /attendance/clock_in` |
| Today (clocked in) | Show "Clock Out" button — calls `POST /attendance/clock_out` |
| Weekly off | Show tooltip: "Weekly Off (Saturday)" |

### Dashboard Widget — Upcoming Holidays

```
┌───────────────────────────┐
│  Upcoming Holidays        │
├───────────────────────────┤
│  🏖 May Day               │
│  May 1 · in 16 days       │
│                           │
│  🇮🇳 Independence Day     │
│  Aug 15 · in 122 days     │
│                           │
│  🎉 Gandhi Jayanti        │
│  Oct 2 · in 170 days      │
├───────────────────────────┤
│  View All Holidays →      │
└───────────────────────────┘
```

Uses `GET /calendar/upcoming?limit=5`

### Holiday List Page (`/holidays` or tab under calendar)

Full year list view with month grouping:

```
┌─────────────────────────────────────────────┐
│  Holidays 2026        [◄ 2025] [2027 ►]    │
├─────────────────────────────────────────────┤
│  January                                     │
│  26 Mon  Republic Day              mandatory │
│                                              │
│  March                                       │
│  14 Sat  Holi                      mandatory │
│  31 Tue  Eid ul-Fitr               optional  │
│                                              │
│  April                                       │
│  03 Fri  Good Friday               optional  │
│  ...                                         │
└─────────────────────────────────────────────┘
```

Uses `GET /calendar/holidays?year=2026`

---

## How Calendar Integrates with Other Modules

### Leave Application from Calendar
1. Employee clicks future date on calendar
2. `actions` array contains `"apply_leave"`
3. Frontend opens leave request form
4. Pre-fills `start_date` with the clicked date
5. Employee selects leave type, end date, reason
6. Submit → `POST /leave_requests`
7. Refresh calendar → date now shows as pending (if approved, turns blue)

### Regularization from Calendar
1. Employee clicks past absent/late date
2. `actions` array contains `"regularize"`
3. Frontend opens regularization form
4. Pre-fills date and original clock in/out (from the day's data)
5. Employee enters corrected times + reason
6. Submit → `POST /attendance_regularizations`
7. Refresh calendar → date shows regularization pending badge

### Clock In/Out from Calendar
1. Today's cell in calendar shows `"clock_in"` or `"clock_out"` in actions
2. Single click → calls the respective API
3. Calendar cell updates in real-time

---

## RBAC

| Feature | Permission needed | Who has it |
|---------|------------------|-----------|
| View calendar | None (just needs employee record) | ALL employees |
| View holidays | None | ALL employees |
| View own attendance | None | ALL employees |
| View own leaves on calendar | None | ALL employees |
| Apply leave from calendar | `leave_request:create:self` | ALL employees |
| Regularize from calendar | `attendance_regularization:create:self` | ALL employees |
| Clock in/out from calendar | None (needs shift) | ALL employees |

No permission checks needed for the calendar page itself — it's all self-scoped data. The backend only returns the current user's attendance, leaves, and applicable holidays.

**HR/Admin**: They see their own calendar like everyone else. They manage holiday calendars via `/manage/holiday_calendars` (separate settings page). The calendar page is NOT a management tool — it's a personal schedule viewer.

---

## API Calls Per Page

| Page | API Call | When |
|------|----------|------|
| Calendar page load | `GET /calendar/monthly?year=&month=` | On mount + month navigation |
| Dashboard | `GET /calendar/upcoming?limit=5` | On mount |
| Holiday list page | `GET /calendar/holidays?year=` | On mount + year navigation |
| Click "Apply Leave" | `POST /leave_requests` (existing) | On form submit |
| Click "Regularize" | `POST /attendance_regularizations` (existing) | On form submit |
| Click "Clock In" | `POST /attendance/clock_in` (existing) | On click |
| Click "Clock Out" | `POST /attendance/clock_out` (existing) | On click |

The monthly calendar is a **single API call** that returns everything the frontend needs — no stitching multiple APIs together.
