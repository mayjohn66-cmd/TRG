## Presentation resources only: preserve geometry attributes and gameplay outcomes.
extends RefCounted

const PARKED_SIZE := Vector2i(32, 32)
const SIZE_META := &"web_3d_active_size"
## 쉬게 하기 전의 갱신 방식 (다시 꺼낼 때 되돌린다).
const MODE_META := &"web_3d_active_update_mode"

static func indexed(source: ArrayMesh) -> ArrayMesh:
	var output := ArrayMesh.new()
	for surface: int in source.get_surface_count():
		var tool := SurfaceTool.new()
		tool.create_from(source, surface)
		tool.index()
		tool.commit(output)
		output.surface_set_material(surface, source.surface_get_material(surface))
	return output

## Keep meshes/shaders warm without retaining every full-size color/depth/MSAA target.
## Printed labels/atlas viewports are 2D and must keep their rendered pixels.
static func park(view: Node) -> void:
	for child: Node in view.find_children("*", "SubViewport", true, false):
		var viewport := child as SubViewport
		if not viewport.own_world_3d or viewport.disable_3d: continue
		if not viewport.has_meta(SIZE_META): viewport.set_meta(SIZE_META, viewport.size)
		if not viewport.has_meta(MODE_META): viewport.set_meta(MODE_META, viewport.render_target_update_mode)
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		viewport.size = PARKED_SIZE

static func restore(view: Node) -> void:
	if not is_instance_valid(view): return
	for child: Node in view.find_children("*", "SubViewport", true, false):
		if child.has_meta(SIZE_META):
			(child as SubViewport).size = child.get_meta(SIZE_META)
			child.remove_meta(SIZE_META)
		# 갱신 방식도 되돌린다: 크기만 되돌리면 스스로 갱신을 켜지 않는 화면(캡슐 기계 등)은 두 번째부터 빈 화면이었다 (1.3.1 일본어 제보)
		if child.has_meta(MODE_META):
			var mode: int = int(child.get_meta(MODE_META))
			if (child as SubViewport).render_target_update_mode == SubViewport.UPDATE_DISABLED:
				(child as SubViewport).render_target_update_mode = mode
			child.remove_meta(MODE_META)
