local gps = require("/programs/pgps")

local function ctl_left(set)
  
end

local function ctl_right(set)
  
end

local function ctl_forward(set)
  
end

local turn_radius = 250
local breaking_distance = 50
local max_allowed_deviation = 2

local function find_cross_tangent(x_1, y_1, r_1, dir_1, x_2, y_2, r_2)
  local m_x = (r_1 * x_2 + r_2 * x_1) / (r_1 + r_2)
  local m_y = (r_1 * y_2 + r_2 * y_1) / (r_1 + r_2)

  local c_x = x_2 - m_x
  local c_y = y_2 - m_y
  local c = math.sqrt(c_x*c_x + c_y*c_y)
  
  local a = math.asin(r_2/c)
  local d = math.sqrt(c*c - r_2*r_2)

  local w = 1
  if dir_1 == "right" then
    w = -1
  end
  
  local f_x = d * w * c_x / c
  local f_y = d * w * c_y / c

  local d_x = f_x * math.cos(a) - f_y * math.sin(a)
  local d_y = f_x * math.sin(a) + f_y * math.cos(a)

  local t = -r_1 / r_2
  
  return {
    x_1 = m_x + d_x,
    y_1 = m_y + d_y,
    x_2 = m_x + d_x * t,
    y_2 = m_y + d_y * t
  }
end

local function find_side_tangent(x_1, y_1, r_1, dir_1, x_2, y_2, r_2)
  local c_x = x_2 - x_1
  local c_y = y_2 - y_1
  local c = math.sqrt(c_x*c_x + c_y*c_y)
  
  local s_x = c_x / (r_2 - r_1)
  local s_y = c_y / (r_2 - r_1)

  local m_x = r_1 * s_x
  local m_y = r_1 * s_y
  local m = math.sqrt(m_x*m_x + m_y * m_y)

  local w = 1
  if dir_1 == "left" then
    w = -1
  end
  
  local a = w * math.asin(r_1 / m)
  
  local f_x = d * c_x / c
  local f_y = d * c_y / c

  local d = math.sqrt(m*m - r_0 * r_0) / r_0
  local d_x = f_x * math.cos(a) - f_y * math.sin(a)
  local d_y = f_x * math.sin(a) + f_y * math.cos(a)

  return {
    x_1 = x_1 - m_x + d_x * r_1,
    y_1 = y_1 - m_y + d_y * r_1,
    x_2 = x_1 - m_x + d_x * r_2,
    y_2 = y_1 - m_y + d_y * r_2
  }
end

local function find_tangent(c_x, c_y, r, dir, t_x, t_y)
  local m_x = c_x - t_x
  local m_y = c_y - t_y
  local m = math.sqrt(m_x*m_x + m_y*m_y)

  local a = math.arcsin(r / m)
  local d = math.sqrt(m*m - r*r)

  local w = 1
  if dir == "right" then
    w = -1
  end

  local f_x = d * w * m_x/m
  local f_y = d * w * m_y/m

  local d_x = f_x * math.cos(a) - f_y * math.sin(a)
  local d_y = f_x * math.sin(a) + f_y * math.cos(a)

  return {
    x_1 = t_x - d_x,
    y_1 = t_x - d_y,
    x_2 = t_x,
    y_2 = t_y
  }
end

local function find_circles_tangent(x_1, y_1, r_1, dir_1, x_2, y_2, r_2, dir_2)
  local dx = x_1 - x_2
  local dy = y_1 - y_2
  local d = math.sqrt(dx*dx + dy*dy)
  if dir_1 == dir_2 and d > math.abs(r_1 - r_2) then
    local x_smaller, y_smaller, r_smaller, x_larger, y_larger, r_larger
    if r_1 <= r_2 then
      x_smaller = x_1
      y_smaller = y_1
      r_smaller = r_1
      x_larger = x_2
      y_larger = y_2
      r_larger = r_2
    else
      x_smaller = x_2
      y_smaller = y_2
      r_smaller = r_2
      x_larger = x_1
      y_larger = y_1
      r_larger = r_1
    end
    if r_smaller == 0 then
      return find_tangent(x_larger, y_larger, r_larger, dir_1, x_smaller, y_smaller)
    else
      return find_side_tangent(x_smaller, y_smaller, r_smaller, dir_1, x_larger, y_larger, r_larger)
    end
  elseif d > r_1 + r_2 then
    return find_cross_tangent(x_1, y_1, r_1, dir_1, x_2, y_2, r_2)
  elseif d == r_1 + r_2 then
    local c_x = (r_1 * x_1 + r_2 * x_2) / (r_1 + r_2)
    local c_y = (r_1 * y_1 + r_2 * y_2) / (r_1 + r_2)
    return {
      x_1 = c_x,
      y_1 = c_y,
      x_2 = c_x,
      y_2 = c_y
    }
  end
  return nil
end

local function compute_heading(d_x, d_z)
  local l = math.sqrt(d_x*d_x + d_z*d_z)
  local heading_x = d_x / l
  local heading_z = d_z / l
  heading_radians = math.acos(-heading_z)
  if heading_x < 0 then
    heading_radians = math.pi*2-heading_radians
  end
  return heading_radians * 180.0 / math.pi
end

local function find_length(path)
  local arc_deg_1
  local arc_deg_2

  if path[1].dir == "left" then
    arc_deg_1 = (path[1].from+360 - path[1].to) % 360
  else
    arc_deg_1 = (path[1].to+360 - path[1].from) % 360
  end

  if path[3].dir == "left" then
    arc_deg_2 = (path[3].from+360 - path[3].to) % 360
  else
    arc_deg_2 = (path[3].to+360 - path[3].from) % 360
  end

  local d_x = path[2].x_2 - path[2].x_1
  local d_z = path[2].y_2 - path[2].y_1

  local arc_length_1 = (arc_deg_1 * math.pi / 180.0) * turn_radius
  local arc_length_2 = (arc_deg_2 * math.pi / 180.0) * turn_radius
  local straight_length = math.sqrt(d_x*d_x + d_z*d_z)

  return arc_length_1 + arc_length_2 + straight_length
end

local function compute_path(x, z, h, t_x, t_z, t_h)
  local h_rad = h * math.pi / 180.0
  local t_h_rad = t_h * math.pi / 180.0
  
  local start_centers = [
    {
      x = x - math.cos(h_rad) * turn_radius,
      z = z - math.sin(h_rad) * turn_radius,
      r = turn_radius,
      dir = "left"
    },
    {
      x = x + math.cos(h_rad) * turn_radius,
      z = z + math.sin(h_rad) * turn_radius,
      r = turn_radius,
      dir = "right"
    },
  ]
  local end_centers
  
  if t_h then
    end_centers = [
      {
        x = t_x - math.cos(t_h_rad) * turn_radius,
        z = t_z - math.sin(t_h_rad) * turn_radius,
        r = turn_radius,
        dir = "left"
      },
      {
        x = t_x + math.cos(t_h_rad) * turn_radius,
        z = t_z + math.sin(t_h_rad) * turn_radius,
        r = turn_radius,
        dir = "right"
      },
    ]
  else
    end_centers = [
      {
        x = t_x - math.cos(t_h_rad) * turn_radius,
        z = t_z - math.sin(t_h_rad) * turn_radius,
        r = 0,
        dir = ""
      }
    ]
  end
  
  local path_candidates = []

  for si = 1, 2 do
    for ei = 1, 2 do
      local x_1 = start_centers[si].x
      local y_1 = start_centers[si].y
      local r_1 = start_centers[si].r
      local dir_1 = start_centers[si].dir
      local x_2 = start_centers[ei].x
      local y_2 = start_centers[ei].y
      local r_2 = start_centers[si].r
      local dir_2 = start_centers[ei].dir
      local tangent = find_circles_tangent(x_1, y_1, r_1, dir_1, x_2, y_2, r_2, dir_2)
      if tangent then
        local t_heading = compute_heading(tangent.x_2 - tangent.x_1, tangent.y_2 - tangent.y_1)
        local p = [
          {
            dir = dir_1,
            from = h,
            to = t_heading,
            x = x_1,
            y = y_1
          },
          tangent,
          {
            dir = dir_2,
            from = t_heading,
            to = t_h,
            x = x_2,
            y = y_2
          }
        ]
        table.insert(1, p)
      end
    end
  end

  local shortest_index = 1
  local shortest_length = find_length(path_candidates[1])

  for i=2, len(path_candidates) do
    local length = find_length(path_candidates[i])
    if length < shortest_length then
      shortest_index = i
      shortest_length = length
    end
  end

  return path_candidates[shortest_index]
end

local function find_shortest_distace(x, z, path)
  local d_x = x - path[1].x
  local d_z = z - path[1].z
  local d = math.sqrt(d_x*d_x + d_z*d_z)

  local shortest_dist = d - turn_radius
  local dir = path[1].dir

  if len(path) == 3 then
    d_x = x - path[3].x
    d_z = z - path[3].z
    d = math.sqrt(d_x*d_x + d_z*d_z)

    if d - turn_radius < shortest_dist then
      shortest_dist = d - turn_radius
      dir = path[3].dir
    end
  end

  local v_x = path[2].x_2 - path[2].x_1
  local v_y = path[2].y_2 - path[2].y_1
  local v = math.sqrt(v_x*v_x + v_y*v_y)

  local p_x = x - path[2].x_1
  local p_y = y - path[2].y_1
  local p = math.sqrt(p_x*p_x + p_y*p_y)

  local a = math.acos((v_x * p_x + v_y * p_y)/(v*p))
  local t = p * math.sin(a)

  if t < shortest_dist then
    shortest_dist = t
    dir = ""
  end

  return shortest_dist, dir
end

local function navigate(target_x, target_z, target_heading)
  local current_x, current_y, current_z, dev = gps.locate()
  local last_x = current_x
  local last_z = current_z
  ctl_forward(true)
  sleep(1)
  current_x, current_y, current_z, dev = gps.locate()
  local arrived = false
  local heading = compute_heading(current_x - last_x, current_z - last_z)
  local path = compute_path(current_x, current_z, heading, target_x, target_z, target_heading)
  while not arrived do
    sleep(0.05)
    current_x, current_y, current_z, dev = gps.locate()
    local delta_x = current_x - last_x
    local delta_z = current_z - last_z
    local delta_l = math.sqrt(delta_x * delta_x + delta_z * delta_z)
    local speed = delta_l * 20

    local dev, dir = find_shortest_distace(current_x, current_z, path)
    if dev > max_allowed_deviation then
      path = compute_path(current_x, current_z, heading, target_x, target_z, target_heading)
      dev, dir = find_shortest_distace(current_x, current_z, path)
    end

    ctl_left(dir == "left")
    ctl_right(dir == "right")
    
    if delta_l > 0 then
      heading = compute_heading(delta_x, delta_z)
    end
    
    ctl_forward(delta_l > breaking_distance)
    arrived = speed < 0.1
  end
  ctl_forward(false)
  ctl_left(false)
  ctl_right(false)
end
