# System Specification: Information Systems Unit (IT Help Desk and Infrastructure)

## Overview
This is one unit of the college system. It manages the IT department: support tickets from students and staff, the college's IT equipment, and the software licenses installed on it.

## Data stored
- People: students and staff, with shared attributes.
- Rooms in buildings.
- IT equipment (computers, servers, printers, ...), with warranty and location.
- Support tickets and their updates.
- Software licenses and where they are installed.

## The 4 screens
1. **Tickets board:** list of tickets, filter by status and priority, create a new ticket.
2. **Ticket details:** ticket data, related equipment, assigned technician, update history, add an update, change status.
3. **Asset inventory:** equipment by type, status and room, with warranties that are about to expire.
4. **Software licenses:** licenses, expiry dates, seats used, and the equipment each license is installed on.

## Shared with other units
Person, Student, Staff and Room are shared across the college units, which makes the integration in Stage C easier.

## Prototype
Interactive prototype built in Google AI Studio (mock data only, no database): https://ai.studio/apps/15d498a3-84aa-45a0-821b-640714ddc801

Screenshots of the 4 screens are in the `screenshots` folder.
