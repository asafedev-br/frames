#include <flutter/runtime_effect.glsl>

// Folha enrolando num cilindro inclinado. Numa página só, o verso é o próprio
// papel; no quadrinho aberto, o verso é a página que vem do outro lado.

uniform vec4 uFolha;    // papel que se move: x, y, largura, altura
uniform vec4 uImagem;   // onde está a imagem da frente
uniform vec4 uImagemV;  // onde está a imagem do verso
uniform vec4 uArea;     // nada é desenhado fora daqui
uniform vec4 uFundo;    // cor que esconde a página de baixo (alfa 0: nenhuma)
uniform vec2 uDobra;    // um ponto do eixo do rolo
uniform vec2 uNormal;   // direção em que a folha enrola
uniform float uRaio;
uniform float uLombada; // x da lombada; negativo quando é página única
uniform float uSombra;
uniform float uEspelho;  // 1 no mangá: a geometria vem refletida
uniform float uLargura;  // largura da tela, para refletir o ponto
uniform sampler2D uFrente;
uniform sampler2D uVerso;

out vec4 cor;

const float PI = 3.14159265;

bool em(vec4 a, vec2 q) {
  return q.x >= a.x && q.y >= a.y && q.x <= a.x + a.z && q.y <= a.y + a.w;
}

// A geometria é calculada refletida; a imagem tem de sair ao direito.
vec2 ponto(vec2 q, vec4 onde) {
  vec2 uv = (q - onde.xy) / onde.zw;
  uv.x = mix(uv.x, 1.0 - uv.x, uEspelho);
  return uv;
}

vec3 frente(vec2 q) {
  return texture(uFrente, ponto(q, uImagem)).rgb;
}

// Verso do ponto q da frente.
vec3 verso(vec2 q, float luz) {
  if (uLombada < 0.0) {
    return mix(vec3(0.95, 0.945, 0.93), frente(q), 0.13) * luz;
  }
  vec2 m = vec2(2.0 * uLombada - q.x, q.y);
  vec4 t = texture(uVerso, ponto(m, uImagemV));
  return t.rgb * luz;
}

// Uma só saída no main: vários returns com textura derrubam alguns Windows.
vec4 pintar() {
  vec2 p = FlutterFragCoord().xy;
  p.x = mix(p.x, uLargura - p.x, uEspelho);
  vec4 cor = vec4(0.0);
  if (!em(uArea, p)) return cor;
  float d = dot(p - uDobra, uNormal);
  float r = uRaio;

  // 1. Aba já virada, deitada por cima.
  if (d <= 0.0) {
    vec2 q = p + uNormal * (PI * r - 2.0 * d);
    if (em(uFolha, q)) {
      float luz = 1.0 - 0.07 * uSombra * (1.0 - clamp(-d / (2.0 * r), 0.0, 1.0));
      cor = vec4(verso(q, luz), 1.0);
      return cor;
    }
  }

  if (d >= 0.0 && d <= r) {
    float a = asin(d / r);
    // 2. Metade de cima do rolo: verso.
    vec2 q = p + uNormal * (r * (PI - a) - d);
    if (em(uFolha, q)) {
      float luz = min(1.0, 0.80 + 0.20 * cos(a) + 0.05 * sin(a));
      cor = vec4(verso(q, mix(1.0, luz, uSombra)), 1.0);
      return cor;
    }
    // 3. Metade de baixo: frente, escurecendo na curva.
    q = p + uNormal * (r * a - d);
    if (em(uFolha, q)) {
      cor = vec4(frente(q) * mix(1.0, 0.62 + 0.38 * cos(a), uSombra), 1.0);
      return cor;
    }
  }

  // 4. Parte ainda deitada, com a sombra da aba.
  if (d < 0.0 && em(uFolha, p)) {
    vec2 aba = p + uNormal * (PI * r - 2.0 * d + r * 0.9);
    float s = em(uFolha, aba) ? 0.0
        : 0.18 * uSombra * (1.0 - clamp(-d / (r * 1.6), 0.0, 1.0));
    cor = vec4(frente(p) * (1.0 - s), 1.0);
    return cor;
  }

  // Antes da dobra ainda não se vê a página de baixo.
  if (d < r && uFundo.a > 0.0) {
    cor = uFundo;
    return cor;
  }

  // Sombra do rolo sobre a página de baixo.
  if (d > r && em(uArea, p)) {
    float s = 0.32 * uSombra * (1.0 - clamp((d - r) / (r * 1.4), 0.0, 1.0));
    cor = vec4(0.0, 0.0, 0.0, s);
  }
  return cor;
}

void main() {
  cor = pintar();
}
