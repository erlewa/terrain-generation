@warning_ignore("integer_division")
extends Node3D

@export var grid_size: int = 1024

@onready var start_button: Button = %StartButton
@onready var terrain: MeshInstance3D = %Terrain

# Reference to rendering device, should only be used on the render thread
var rd: RenderingDevice

var simulate: bool = false

var ping_pong: bool = true # true = a_to_b; false = b_to_a

# Terrain Data
var material: ShaderMaterial
var texture_a: Texture2DRD
var texture_b: Texture2DRD

# Store information needed to call a compute shader
var uniform_set_a_to_b: RID
var uniform_set_b_to_a: RID
var pipeline: RID
var shader: RID

func _ready() -> void:		
	RenderingServer.call_on_render_thread(setup_compute_shader.bind())
	RenderingServer.call_on_render_thread(generate_initial_terrain.bind())

# Save heightmap to disk
func _on_save_button_pressed() -> void:
	var img = (texture_a if ping_pong else texture_b).get_image()
	print(img)
	
	var file_name = "height_map"
	var file_path = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var full_path = file_path + "/" + file_name + ".png"
	
	var i = 1
	while FileAccess.file_exists(full_path):
		full_path = file_path + "/" + file_name + "(" + str(i) + ").png"
		i += 1
	
	img.save_png(full_path)
	print("Saved image to ", full_path)
	
func _on_start_button_pressed() -> void:
	simulate = !simulate
	if simulate:
		start_button.text = "Pause Simulation"
	else:
		start_button.text = "Resume Simulation"

func _process(_delta: float) -> void:
	if simulate:
		RenderingServer.call_on_render_thread(step_simulation)

# Cleanup resources
func _exit_tree() -> void:
	rd.free_rid(uniform_set_a_to_b)
	rd.free_rid(uniform_set_b_to_a)
	rd.free_rid(texture_a.texture_rd_rid)
	rd.free_rid(texture_b.texture_rd_rid)
	rd.free_rid(pipeline)
	rd.free_rid(shader)
	
##########################################################
# Below this point is designed to be run on the rendering thread

func create_heightmap_texture():
	var fmt := RDTextureFormat.new()
	fmt.width = grid_size
	fmt.height = grid_size
	fmt.format = RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT
	fmt.texture_type = RenderingDevice.TEXTURE_TYPE_2D
	fmt.usage_bits = (
		RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT |
		RenderingDevice.TEXTURE_USAGE_STORAGE_BIT |
		RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
	)
	var view := RDTextureView.new()
	var texture: RID = rd.texture_create(fmt, view)
	
	var texture_2drd := Texture2DRD.new()
	texture_2drd.texture_rd_rid = texture
	return texture_2drd
	
# Create a half a ping pong uniform_set
func create_ping_pong_set(read_buffer: RID, write_buffer: RID) -> RID:
	# Create a uniform to assign the buffer to the rendering device
	var read_uniform := RDUniform.new()
	read_uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	read_uniform.binding = 0 # this needs to match the "binding" in our shader file
	read_uniform.add_id(read_buffer)
	
	var write_uniform := RDUniform.new()
	write_uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	write_uniform.binding = 1 # this needs to match the "binding" in our shader file
	write_uniform.add_id(write_buffer)
	
	return rd.uniform_set_create([read_uniform, write_uniform], shader, 0)

# Do initial setup for compute shader
func setup_compute_shader():
	rd = RenderingServer.get_rendering_device()
	
	var shader_file := load("res://shaders/exercises/compute_example.glsl")
	var shader_spirv: RDShaderSPIRV = shader_file.get_spirv()
	if shader_spirv.compile_error_compute != "":
		push_error(shader_spirv.compile_error_compute)
	shader = rd.shader_create_from_spirv(shader_spirv)
	
	texture_a = create_heightmap_texture()
	texture_b = create_heightmap_texture()
	
	material = terrain.mesh.surface_get_material(0)
	if material:
		material.set_shader_parameter("height_map", texture_a)

	uniform_set_a_to_b = create_ping_pong_set(texture_a.texture_rd_rid, texture_b.texture_rd_rid)
	uniform_set_b_to_a = create_ping_pong_set(texture_b.texture_rd_rid, texture_a.texture_rd_rid)
	
	pipeline = rd.compute_pipeline_create(shader)

# Pre-condition: setup_compute_shader() has been run
func generate_initial_terrain():
	var shader_file := load("res://shaders/initial_terrain/fbm.glsl")
	var shader_spirv: RDShaderSPIRV = shader_file.get_spirv()
	if shader_spirv.compile_error_compute != "":
		push_error(shader_spirv.compile_error_compute)
	var terrain_shader = rd.shader_create_from_spirv(shader_spirv)
	
	var terrain_pipeline = rd.compute_pipeline_create(terrain_shader)
	
	# Generate Initial Terrain with FBM
	var compute_list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(compute_list, terrain_pipeline)
	rd.compute_list_bind_uniform_set(compute_list, uniform_set_b_to_a, 0)
	rd.compute_list_dispatch(compute_list, grid_size / 8, grid_size / 8, 1)
	rd.compute_list_end()
	
	print("Generated initial terrain")
	
	
# Pre-condition: setup_compute_shader() has been run
func step_simulation():
	var active_set = uniform_set_a_to_b if ping_pong else uniform_set_b_to_a
	ping_pong = !ping_pong
	
	var compute_list := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(compute_list, pipeline)
	rd.compute_list_bind_uniform_set(compute_list, active_set, 0)
	rd.compute_list_dispatch(compute_list, grid_size / 8, grid_size / 8, 1)
	rd.compute_list_end()
	
	print("Last written texture is " + ("a" if ping_pong else "b"))
