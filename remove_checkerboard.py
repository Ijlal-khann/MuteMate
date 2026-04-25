from PIL import Image
import os

def kill_checkerboard(path):
    print(f"Cleaning {path}...")
    img = Image.open(path).convert("RGBA")
    data = img.getdata()
    
    new_data = []
    for item in data:
        r, g, b, a = item
        
        # Checkerboard patterns usually consist of white and light grey pixels
        # White: (255, 255, 255)
        # Light Grey: (204, 204, 204) or similar (usually r==g==b)
        
        is_bg = False
        # Case 1: Pure white
        if r > 240 and g > 240 and b > 240:
            is_bg = True
        # Case 2: Light grey (standard checkerboard grey is #cccccc or #dcdcdc)
        elif abs(r-g) < 5 and abs(g-b) < 5 and r > 180:
            is_bg = True
        # Case 3: Very dark/transparent pixels that might be artifacts
        elif a < 50:
            is_bg = True
            
        if is_bg:
            new_data.append((0, 0, 0, 0)) # Make transparent
        else:
            new_data.append(item) # Keep original
            
    img.putdata(new_data)
    img.save(path, "PNG")
    print(f"Saved {path}")

paths = [
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\fox_mascot.png",
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\robot_mascot.png"
]

for p in paths:
    if os.path.exists(p):
        kill_checkerboard(p)
    else:
        print(f"Not found: {p}")
