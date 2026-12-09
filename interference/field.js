const $ = id => document.getElementById(id);
const field = $('field'), overlay = $('overlay'), screen = $('screen');
const octx = overlay.getContext('2d');
const sctx = screen.getContext('2d');
const gl = field.getContext('webgl', { antialias: false, premultipliedAlpha: false });
if (!gl) document.body.textContent = 'WebGL is not available in this browser.';

const VERT = `
attribute vec2 p;
void main() { gl_Position = vec4(p, 0.0, 1.0); }`;

const FRAG = `
precision highp float;
uniform vec2 uRes;      // device pixels
uniform float uDpr;
uniform vec2 uS0, uS1;  // css px, y down
uniform float uK, uPhi, uT, uA1, uMode;

float falloff(float r) { return inversesqrt(r / 20.0 + 1.0); }

vec3 diverging(float v) {
  vec3 neg = vec3(0.05, 0.35, 0.95);
  vec3 pos = vec3(1.00, 0.55, 0.12);
  vec3 mid = vec3(0.02, 0.03, 0.06);
  float a = smoothstep(0.0, 1.0, abs(v));
  vec3 c = mix(mid, v > 0.0 ? pos : neg, a);
  return c + vec3(pow(abs(v), 4.0) * 0.6);
}

vec3 inferno(float t) {
  t = clamp(t, 0.0, 1.0);
  const vec3 c0 = vec3(0.0002189, 0.0016510, -0.0194808);
  const vec3 c1 = vec3(0.1065134, 0.5639564, 3.9327123);
  const vec3 c2 = vec3(11.6024931, -3.9728531, -15.9423941);
  const vec3 c3 = vec3(-41.7039959, 17.4363988, 44.3541452);
  const vec3 c4 = vec3(77.1629356, -33.4023589, -81.8073092);
  const vec3 c5 = vec3(-71.3194283, 32.6260642, 73.2095198);
  const vec3 c6 = vec3(25.1311262, -12.2426658, -23.0703250);
  return c0 + t*(c1 + t*(c2 + t*(c3 + t*(c4 + t*(c5 + t*c6)))));
}

void main() {
  vec2 q = vec2(gl_FragCoord.x, uRes.y - gl_FragCoord.y) / uDpr;
  float r0 = length(q - uS0), r1 = length(q - uS1);
  float a0 = falloff(r0), a1 = uA1 * falloff(r1);
  float norm = max(1.0 + uA1, 1e-3);
  float front = uT / uK;
  float on0 = 1.0 - smoothstep(front - 2.0, front, r0);
  float on1 = 1.0 - smoothstep(front - 2.0, front, r1);
  a0 *= on0; a1 *= on1;
  vec3 col;
  if (uMode < 0.5) {
    float v = (a0 * cos(uK * r0 - uT) + a1 * cos(uK * r1 - uT + uPhi)) / norm;
    col = diverging(clamp(v * 1.6, -1.0, 1.0));
  } else if (uMode < 1.5) {
    float I = a0*a0 + a1*a1 + 2.0*a0*a1*cos(uK * (r1 - r0) + uPhi);
    col = inferno(pow(I / (norm * norm), 0.7));
  } else {
    const float TAU = 6.2831853;
    float d0 = abs(mod(uK * r0 - uT + 3.1415927, TAU) - 3.1415927) / uK * uDpr;
    float d1 = abs(mod(uK * r1 - uT + uPhi + 3.1415927, TAU) - 3.1415927) / uK * uDpr;
    float w = 0.6 * uDpr;
    float l0 = (1.0 - smoothstep(w * 0.5, w * 1.5, d0)) * min(1.0, a0 * 1.6);
    float l1 = (1.0 - smoothstep(w * 0.5, w * 1.5, d1)) * min(1.0, a1 * 1.6);
    float I = a0*a0 + a1*a1 + 2.0*a0*a1*cos(uK * (r1 - r0) + uPhi);
    col = inferno(pow(I / (norm * norm), 0.7)) * 0.2;
    col += vec3(0.25, 0.85, 1.0) * l0 * 0.5;
    col += vec3(1.0, 0.35, 0.8) * l1 * 0.5;
    col += vec3(1.0) * l0 * l1 * 0.2;   // crest meets crest
    col = min(col, vec3(0.75));
  }
  gl_FragColor = vec4(col, 1.0);
}`;

function shader(type, src) {
  const s = gl.createShader(type);
  gl.shaderSource(s, src); gl.compileShader(s);
  if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(s));
  return s;
}
const prog = gl.createProgram();
gl.attachShader(prog, shader(gl.VERTEX_SHADER, VERT));
gl.attachShader(prog, shader(gl.FRAGMENT_SHADER, FRAG));
gl.linkProgram(prog);
gl.useProgram(prog);
const buf = gl.createBuffer();
gl.bindBuffer(gl.ARRAY_BUFFER, buf);
gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
const loc = gl.getAttribLocation(prog, 'p');
gl.enableVertexAttribArray(loc);
gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
const U = {};
for (const n of ['uRes', 'uDpr', 'uS0', 'uS1', 'uK', 'uPhi', 'uT', 'uA1', 'uMode']) U[n] = gl.getUniformLocation(prog, n);
