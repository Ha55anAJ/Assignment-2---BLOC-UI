"""Seed the six personalized rooms into the local Firestore emulator."""

import argparse
import json
from urllib.request import Request, urlopen


def seed_rooms(roll_number):
    digits = ''.join(filter(str.isascii, filter(str.isdigit, roll_number)))
    if not digits:
        raise ValueError('Use a roll number with at least one digit.')
    last_four = digits[-4:].zfill(4)
    capacity = int(last_four) % 8 + 2
    for number in range(1, 7):
        room_id = f'Room-{last_four}-{number}'
        fields = {
            'name': {'stringValue': room_id},
            'floor': {'integerValue': str(1 if number % 2 else 2)},
            'capacity': {'integerValue': str(capacity)},
        }
        request = Request(
            'http://127.0.0.1:8080/v1/projects/demo-iba-roombook'
            f'/databases/(default)/documents/rooms/{room_id}',
            method='PATCH',
            data=json.dumps({'fields': fields}).encode(),
            headers={'Content-Type': 'application/json', 'Authorization': 'Bearer owner'},
        )
        with urlopen(request, timeout=10):
            print(room_id)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('roll_number')
    seed_rooms(parser.parse_args().roll_number)
