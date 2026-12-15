"""Regenerates every image: python3 tool/generate_art.py [food|people|props]"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import art_food, art_people, art_props
only = sys.argv[1:]
for n, m in (('food', art_food), ('people', art_people), ('props', art_props)):
    if not only or n in only: print(n, flush=True); m.build()
