from PIL import Image, ImageDraw
import os

def remove_background_flood(input_path, output_path):
    print(f"Processing {input_path}...")
    img = Image.open(input_path).convert("RGBA")
    width, height = img.size
    
    # Simple flood fill from corners to make background transparent
    # We'll target the common "checkerboard" colors or any color at the edges
    data = img.load()
    
    # We'll use a seed point (0,0) and flood fill everything that's "background-ish"
    # To handle checkerboards, we might need a more complex approach, but let's try a color-range removal first.
    
    new_img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    new_data = new_img.load()
    
    # Checkerboards are usually shades of grey and white.
    # We'll remove pixels that are very close to white or light grey IF they are part of the background.
    # For now, let's just remove anything that looks like a typical checkerboard color globally, 
    # but only if it's not part of the mascot (this is risky).
    
    # Better approach: Flood fill from all four corners.
    from collections import deque
    
    visited = set()
    q = deque([(0,0), (width-1, 0), (0, height-1), (width-1, height-1)])
    
    # Mascot colors are usually vibrant. Background is grey/white.
    while q:
        x, y = q.popleft()
        if (x, y) in visited: continue
        if x < 0 or x >= width or y < 0 or y >= height: continue
        
        r, g, b, a = data[x, y]
        
        # If it's a "background" color (grey or white)
        # Standard checkerboard is (255,255,255) and (204,204,204)
        is_bg = False
        if r == g == b and r > 180: # Light grey or white
            is_bg = True
        elif abs(r-204) < 10 and abs(g-204) < 10 and abs(b-204) < 10: # Grey grid
            is_bg = True
            
        if is_bg:
            visited.add((x, y))
            # Mark as transparent in new_data implicitly (it's initialized to 0,0,0,0)
            # Add neighbors
            for dx, dy in [(0,1), (0,-1), (1,0), (-1,0)]:
                q.append((x+dx, y+dy))
        else:
            # It's part of the mascot
            pass

    # Copy mascot pixels
    for y in range(height):
        for x in range(width):
            if (x, y) not in visited:
                new_data[x, y] = data[x, y]
                
    new_img.save(output_path, "PNG")
    print(f"Saved to {output_path}")

paths = [
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\fox_mascot.png",
    r"c:\Users\Ammar\Desktop\MuteMate\assets\dashboard\robot_mascot.png"
]

for p in paths:
    if os.path.exists(p):
        remove_background_flood(p, p)
    else:
        print(f"Not found: {p}")
