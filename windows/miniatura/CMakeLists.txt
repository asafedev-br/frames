# Miniatura do Explorer: mostra a capa no lugar do ícone do Frames.
add_library(frames_miniatura SHARED miniatura.cpp miniatura.def)
target_compile_features(frames_miniatura PRIVATE cxx_std_17)
target_compile_options(frames_miniatura PRIVATE /W4 /EHsc /utf-8)
# Roda dentro de um processo do Windows: não depende do Visual C++ instalado.
set_property(TARGET frames_miniatura PROPERTY
  MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")
target_link_libraries(frames_miniatura PRIVATE
  ole32 shlwapi windowscodecs gdi32)
