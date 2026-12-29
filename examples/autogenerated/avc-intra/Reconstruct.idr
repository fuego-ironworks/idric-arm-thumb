module Reconstruct

import Shared

-- H.264 sections 8.3.3 and 8.3.4. The entire slice is intra, so only
-- the first row and first column lack predictor samples.
pitch, span_size, origin, destination, x, y, sample, prediction : Value
pitch = Local 32
span_size = Local 33
origin = Local 34
destination = Local 35
x = Local 36
y = Local 37
sample = Local 38
prediction = Local 39

geometry : List Step
geometry =
  [ Decide plane_id
      [ SetLocal pitch 160, SetLocal span_size 8
      , SetLocal origin (76800 + (plane_id - 1) * 19200) ]
      [ SetLocal pitch 320, SetLocal span_size 16, SetLocal origin 0 ]
  , SetLocal origin (origin + (row * pitch + column) * span_size) ]

top_sample, left_sample : Value -> Value
top_sample offset = ByteAt OutputBytes (origin - pitch + offset)
left_sample offset = ByteAt OutputBytes (origin - 1 + offset * pitch)

clip_sample : List Step
clip_sample =
  [ Decide (below sample 0) [SetLocal sample 0] []
  , Decide (above sample 255) [SetLocal sample 255] [] ]

-- Each chroma 4*4 region uses its own mean. On the diagonal, use
-- both edges if available. The top-right favours the top edge and
-- the bottom-left favours the left. Luma has one mean over 16*16.
dc_width, dc_shift, dc_x, dc_y, count, use_top, use_left, edge_sum : Value
dc_width = Local 40
dc_shift = Local 41
dc_x = Local 42
dc_y = Local 43
count = Local 44
use_top = Local 45
use_left = Local 46
edge_sum = Local 47

dc_means : List Step
dc_means =
  [ Decide plane_id
      [SetLocal dc_width 4, SetLocal dc_shift 2]
      [SetLocal dc_width 16, SetLocal dc_shift 4]
  , SetLocal dc_y 0
  , While (below dc_y span_size)
      [ SetLocal dc_x 0
      , While (below dc_x span_size)
          [ SetLocal use_top (above row 0), SetLocal use_left (above column 0)
          , Decide (both use_top use_left)
              [ Decide (above dc_x dc_y) [SetLocal use_left 0] []
              , Decide (below dc_x dc_y) [SetLocal use_top 0] [] ] []
          , SetLocal edge_sum 0, SetLocal count 0
          , While (below count dc_width)
              [ Decide use_top [SetLocal edge_sum (edge_sum + top_sample (dc_x + count))] []
              , Decide use_left [SetLocal edge_sum (edge_sum + left_sample (dc_y + count))] []
              , advance count ]
          , Decide (use_top + use_left)
              [SetLocal sample (right_by (edge_sum + right_by (dc_width * (use_top + use_left)) 1)
                                         (dc_shift + both use_top use_left))]
              [SetLocal sample 128]
          , SetWord 4 (right_by (dc_y * 2 + dc_x) dc_shift) sample
          , SetLocal dc_x (dc_x + dc_width) ]
      , SetLocal dc_y (dc_y + dc_width) ] ]

-- The last term in each gradient uses the common upper-left sample.
centre, multiplier, gradient_x, gradient_y, intercept : Value
centre = Local 48
multiplier = Local 49
gradient_x = Local 50
gradient_y = Local 51
intercept = Local 52

slope : (Value -> Value) -> Value -> Step
slope edge accumulator =
  SetLocal accumulator (accumulator + count * (edge (centre + count) - edge (centre - count)))

gradients : List Step
gradients =
  [ Require row, Require column
  , Decide plane_id
      [SetLocal centre 3, SetLocal multiplier 34]
      [SetLocal centre 7, SetLocal multiplier 5]
  , SetLocal gradient_x 0, SetLocal gradient_y 0, SetLocal count 1
  , While (below count (centre + 2))
      [ slope top_sample gradient_x, slope left_sample gradient_y, advance count ]
  , SetLocal gradient_x (signed_right (gradient_x * multiplier + 32) 6)
  , SetLocal gradient_y (signed_right (gradient_y * multiplier + 32) 6)
  , SetLocal intercept ((top_sample (span_size - 1) + left_sample (span_size - 1)) * 16 +
                        16 - centre * (gradient_x + gradient_y)) ]

fill_square : List Step -> List Step
fill_square get_sample =
  [ SetLocal y 0
  , While (below y span_size)
      [ SetLocal x 0, SetLocal destination (origin + y * pitch)
      , While (below x span_size)
          (get_sample ++ [SetByte destination sample, advance destination, advance x])
      , advance y ] ]

predict_plane : List Step
predict_plane =
  [ Call "geometry", Require (below mode 4), SetLocal prediction mode
  -- Luma modes: vertical, horizontal, DC, plane. Chroma swaps 0 and 2.
  , Decide plane_id [Decide (below mode 3) [SetLocal prediction (2 - mode)] []] []
  , Decide (same prediction 0)
      ([Require row] ++ fill_square [SetLocal sample (top_sample x)])
      [ Decide (same prediction 1)
          ([Require column] ++ fill_square [SetLocal sample (left_sample y)])
          [ Decide (same prediction 2)
              ([Call "dc_means"] ++
               fill_square [SetLocal sample (WordAt 4 (right_by y dc_shift * 2 + right_by x dc_shift))])
              ([Call "gradients"] ++
               fill_square ([SetLocal sample (signed_right (intercept + gradient_x * x + gradient_y * y) 5)] ++
                            clip_sample)) ] ] ]

-- Each 4-point pass writes transposed data, so two row passes apply
-- the horizontal and vertical transforms and restore raster order.
line, base_index, a, b, c, d, even_sum, even_diff, odd_sum, odd_diff : Value
line = Local 53
base_index = Local 54
a = Local 55
b = Local 56
c = Local 57
d = Local 58
even_sum = Local 59
even_diff = Local 60
odd_sum = Local 61
odd_diff = Local 62

pass : Bool -> Int -> Int -> Value -> List Step -> List Step
pass dc_pass source target scale butterfly =
  [ SetLocal line 0
  , While (below line 4)
      ([ SetLocal base_index (line * 4)
       , SetLocal a (WordAt source base_index), SetLocal b (WordAt source (base_index + 1))
       , SetLocal c (WordAt source (base_index + 2)), SetLocal d (WordAt source (base_index + 3)) ] ++
       butterfly ++
       [ SetWord target line ((even_sum + odd_sum) * scale)
       , SetWord target (4 + line) ((even_diff + odd_diff) * scale)
       , SetWord target ((if dc_pass then 12 else 8) + line) ((even_diff - odd_diff) * scale)
       , SetWord target ((if dc_pass then 8 else 12) + line) ((even_sum - odd_sum) * scale)
       , advance line ]) ]

-- QP 26 gives LevelScale(2,0,0) = 16 * 13. The DC transforms in
-- 8.5.9 and 8.5.10 divide this exactly by four and two respectively.
hadamard : List Step
hadamard =
  [ SetLocal even_sum (a + d), SetLocal even_diff (a - d)
  , SetLocal odd_sum (b + c), SetLocal odd_diff (b - c) ]

luma_dc : List Step
luma_dc = pass True 0 3 1 hadamard ++ pass True 3 2 52 hadamard

chroma_dc : List Step
chroma_dc =
  [ SetLocal base_index (12 + plane_id * 4)
  , SetLocal a (WordAt 0 0 + WordAt 0 1), SetLocal b (WordAt 0 0 - WordAt 0 1)
  , SetLocal c (WordAt 0 2 + WordAt 0 3), SetLocal d (WordAt 0 2 - WordAt 0 3)
  , SetWord 2 base_index ((a + c) * 104)
  , SetWord 2 (base_index + 1) ((b + d) * 104)
  , SetWord 2 (base_index + 2) ((a - c) * 104)
  , SetWord 2 (base_index + 3) ((b - d) * 104) ]

-- H.264 8.5.11. At QP 26 the three AC scales are 16 * (13, 16, 20).
-- Table 0 has already been inverse scanned into 4*4 raster order.
normalization : Value
normalization = Local 63

dc_value, adjustment : Value
dc_value = Local 64
adjustment = Local 65

inverse_scale : List Step
inverse_scale =
  [ SetWord 3 0 dc_value
  , SetLocal count 1
  , While (below count 16)
      [ SetLocal normalization 256
      , Decide (same (both count 5) 0) [SetLocal normalization 208] []
      , Decide (same (both count 5) 5) [SetLocal normalization 320] []
      , SetWord 3 count (WordAt 0 count * normalization), advance count ] ]

integer_transform : List Step
integer_transform =
  [ SetLocal even_sum (a + c), SetLocal even_diff (a - c)
  , SetLocal odd_sum (b + signed_right d 1), SetLocal odd_diff (signed_right b 1 - d) ]

add_pixels : Value -> List Step
add_pixels change =
  [ Call "geometry"
  , SetLocal destination (origin + (tile_y * pitch + tile_x) * 4)
  , SetLocal count 0
  , While (below count 16)
      ([ SetLocal sample (ByteAt OutputBytes destination + change) ] ++
       clip_sample ++
       [ SetByte destination sample, advance count, advance destination
       , Decide (same (both count 3) 0) [SetLocal destination (destination + pitch - 4)] [] ]) ]

-- A tile with zero AC has a uniform residual. If its rounded DC
-- vanishes, the prediction already contains its final samples.
add_tile : List Step
add_tile =
  [ Decide plane_id
      [SetLocal base_index (12 + plane_id * 4 + tile_y * 2 + tile_x)]
      [SetLocal base_index (tile_y * 4 + tile_x)]
  , SetLocal dc_value (WordAt 2 base_index)
  , Decide total_coeff
      (inverse_scale ++ pass False 3 4 1 integer_transform ++ pass False 4 3 1 integer_transform ++
       add_pixels (signed_right (WordAt 3 count + 32) 6))
      [ SetLocal adjustment (signed_right (dc_value + 32) 6)
      , Decide adjustment (add_pixels adjustment) [] ] ]

public export
reconstruct_helpers : List (String, List Step)
reconstruct_helpers =
  [ ("geometry", geometry), ("dc_means", dc_means), ("gradients", gradients)
  , ("predict_plane", predict_plane), ("luma_dc", luma_dc)
  , ("chroma_dc", chroma_dc), ("add_tile", add_tile) ]
