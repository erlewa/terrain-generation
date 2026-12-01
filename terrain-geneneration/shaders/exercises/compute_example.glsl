#[compute]
#version 450

// Invocations in the (x, y, z) dimension
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

// A binding to the buffer we create in our script
layout(set = 0, binding = 0, rgba32f) uniform restrict readonly image2D read_buffer;

layout(set = 0, binding = 1, rgba32f) uniform restrict writeonly image2D write_buffer;

// The code we want to execute in each invocation
void main() {
    ivec2 coords = ivec2(gl_GlobalInvocationID.xy);
    float u = imageLoad(read_buffer, coords + ivec2(0, 1)).x;
    float l = imageLoad(read_buffer, coords + ivec2(1, 0)).x;
    float d = imageLoad(read_buffer, coords + ivec2(0, -1)).x;
    float r = imageLoad(read_buffer, coords + ivec2(-1, 0)).x;
    float c = imageLoad(read_buffer, coords).x;
    float avg = (u + l + d + r + c) / 5.0;
    imageStore(write_buffer, coords, vec4(avg, 0.0, 0.0, 1.0));
}
