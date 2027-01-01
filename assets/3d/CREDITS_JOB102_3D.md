# Job 102 — Real-Time 3D Murmillo Credits & Licences

All 3D assets and animation references used in Job 102 are free and open-licence for use in Rudis:

1. **Base Humanoid Mesh (`GEO-body_male_realistic`)**
   - Source: Blender Studio Human Base Meshes Bundle (official Blender Foundation demo asset)
   - Licence: **CC0 1.0 Universal (Public Domain)**
   - Usage: Decimated (~4,866 tris) and rigged in Blender 4.2.23 LTS for mobile WebGL2 real-time skinning.

2. **Murmillo Gear & Textures**
   - Source: Original procedural/sculpted Blender geometry and painted scutum texture (`scutum_tex.png`, 512×1024) authored for Rudis in `build_murmillo_3d.py` (Job 94 Approach B) and upgraded/optimized in `sprint16-job102-3d/build_murmillo_base.py` (crested Murmillo helmet with grille visor, segmented bronze manica, fitted crimson subligaculum, studded leather balteus belt, single left-shin bronze ocrea, curved winged rectangular scutum, Pompeii gladius).
   - Licence: **Original project work (Rudis)** — full rights owned by Wim Bosmans.

3. **Motion Reference (CMU Graphics Lab Motion Capture Database)**
   - Source: Carnegie Mellon University Motion Capture Database (`mocap.cs.cmu.edu`), BVH conversion by Bruce Hahne (`cgspeed.com`), archived locally in `/workspace/rudis-art/sprint14-job94-v2/mocap/` and `sprint14-job94-v4-compare/approach_b/mocap/`.
   - Licence: **Free for all uses** (CMU Graphics Lab / Bruce Hahne `READMEFIRST.txt` explicitly permits commercial and non-commercial use without restriction).
   - Usage: Reference timing and biomechanics for combat steps, thrusts, supine fall, and get-up; final 13 clips authored with analytical zero-twist 2-bone Leg IK for exact guard-stance continuity and zero foot sliding on the arena sand.

4. **Tools**
   - Blender 4.2.23 LTS (GPL — exported GLB output is unencumbered), Godot 4.7.2 (MIT).
