# Nav

Grid pathfinding for Brain-driven bodies: nav_grid
owns the walkable grid and A*, navigator owns per-body
path state with repath throttling and failed-route
backoff (Act 2 lag hunt). The Brain asks where to
steer; the motor still drives, so abilities apply.
