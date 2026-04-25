from PIL import Image
import os
from collections import deque

def clean_mascot(path):
    print(f"Cleaning {path}...")
    img = Image.open(path).convert("RGBA")
    width, height = img.size
    data = img.load()
    
    # Create output image
    new_img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    new_data = new_img.load()
    
    visited = set()
    # Seed points: All four corners
    q = deque([(0,0), (width-1, 0), (0, height-1), (width-1, height-1)])
    
    bg_pixels = set()
    
    while q:
        curr = q.popleft()
        if curr in visited: continue
        x, y = curr
        if x < 0 or x >= width or y < 0 or y >= height: continue
        
        visited.add(curr)
        r, g, b, a = data[x, y]
        
        # Background criteria: 
        # 1. Very transparent
        # 2. Near white
        # 3. Light grey (R==G==Bish and > 180)
        is_bg = False
        if a < 100:
            is_bg = True
        elif r > 230 and g > 230 and b > 230:
            is_bg = True
        elif abs(r-g) < 10 and abs(g-b) < 10 and r > 150:
            is_bg = True
            
        if is_bg:
            bg_pixels.add(curr)
            # Add neighbors
            for dx, dy in [(0,1), (0,-1), (1,0), (-1,0)]:
                q.append((x+dx, y+dy))

    # Copy mascot pixels
    for y in range(height):
        for x in range(width):
            if (x, y) not in bg_pixels:
                new_data[x, y] = data[x, y]
                
    new_img.save(path, "PNG")
    print(f"Cleaned and saved {path}")

paths = [
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\fox_mascot.png",
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\robot_mascot.png"
]

for p in paths:
    if os.path.exists(p):
        clean_mascot(p)
    else:
        print(f"Not found: {p}")
