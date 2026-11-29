extends Node3D

@onready var output_texture: SubViewport = %InitialState

# Create a local rendering device.
var rd := RenderingServer.create_local_rendering_device()

var ping_pong: bool = false

# Store information needed to call a compute shader
var uniform_set_a_to_b: RID
var uniform_set_b_to_a: RID
var buffer_a: RID
var buffer_b: RID
var pipeline: RID
var shader: RID

##################################
#  Setup and Run Compute Shader  #
##################################

func _ready() -> void:
	setup_compute_shader()
	run_compute_shader(5)

# Create a half a ping pong uniform_set
func create_ping_pong(read_buffer: RID, write_buffer: RID) -> RID:
	# Create a uniform to assign the buffer to the rendering device
	var read_uniform := RDUniform.new()
	read_uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	read_uniform.binding = 0 # this needs to match the "binding" in our shader file
	read_uniform.add_id(read_buffer)
	
	var write_uniform := RDUniform.new()
	write_uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
	write_uniform.binding = 1 # this needs to match the "binding" in our shader file
	write_uniform.add_id(write_buffer)
	
	return rd.uniform_set_create([read_uniform, write_uniform], shader, 0)

# Do initial setup for compute shader
func setup_compute_shader():
	var shader_file := load("res://shaders/exercises/compute_example.glsl")
	var shader_spirv: RDShaderSPIRV = shader_file.get_spirv()
	if shader_spirv.compile_error_compute != "":
		push_error(shader_spirv.compile_error_compute)
	shader = rd.shader_create_from_spirv(shader_spirv)
	
	
	# Prepare our data. We use floats in the shader, so we need 32 bit.
	var input := PackedFloat32Array([1, 2, 3, 4, 5, 6, 7, 8, 9, 10])
	var input_bytes := input.to_byte_array()

	# Create a storage buffer that can hold our float values.
	# Each float has 4 bytes (32 bit) so 10 x 4 = 40 bytes
	buffer_a = rd.storage_buffer_create(input_bytes.size(), input_bytes)
	buffer_b = rd.storage_buffer_create(input_bytes.size(), input_bytes)

	uniform_set_a_to_b = create_ping_pong(buffer_a, buffer_b)
	uniform_set_b_to_a = create_ping_pong(buffer_b, buffer_a)
	
	pipeline = rd.compute_pipeline_create(shader)

func run_compute_shader(iterations: int):
	ping_pong = true # true = a_to_b; false = b_to_a
	var active_set
	
	var compute_list := rd.compute_list_begin()
	for i in range(iterations):
		active_set = uniform_set_a_to_b if ping_pong else uniform_set_b_to_a
		ping_pong = !ping_pong
		
		rd.compute_list_bind_compute_pipeline(compute_list, pipeline)
		rd.compute_list_bind_uniform_set(compute_list, active_set, 0)
		rd.compute_list_dispatch(compute_list, 5, 1, 1)
		if i != iterations - 1:
			rd.compute_list_add_barrier(compute_list)
	
	rd.compute_list_end()
	
	# Submit to GPU and wait for sync
	rd.submit()
	rd.sync()
	
	# Read back the data from the buffer
	var output_bytes := rd.buffer_get_data(buffer_a if ping_pong else buffer_b)
	var output := output_bytes.to_float32_array()
	
	print("Last written buffer is " + ("a" if ping_pong else "b"))
	print("\nOutput: ", output)

# Save heightmap to disk
func _on_save_button_pressed() -> void:
	var img = output_texture.get_texture().get_image()
	
	var file_name = "height_map"
	var file_path = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var full_path = file_path + "/" + file_name + ".png"
	
	var i = 1
	while FileAccess.file_exists(full_path):
		full_path = file_path + "/" + file_name + "(" + str(i) + ").png"
		i += 1
	
	img.save_png(full_path)
	print("Saved image to ", full_path)

# Cleanup resources
func _exit_tree() -> void:
	rd.free_rid(uniform_set_a_to_b)
	rd.free_rid(uniform_set_b_to_a)
	rd.free_rid(buffer_a)
	rd.free_rid(buffer_b)
	rd.free_rid(pipeline)
	rd.free_rid(shader)
