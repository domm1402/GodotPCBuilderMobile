extends RefCounted
class_name PCCompatibility

const CPU_SPECS := {
	"AMD Ryzen 7 7800X3D": {"socket":"AM5", "ram":"DDR5", "tdp":120},
	"AMD Ryzen 9 9950X": {"socket":"AM5", "ram":"DDR5", "tdp":170},
	"Intel Core i7-14700K": {"socket":"LGA1700", "ram":"DDR5", "tdp":253}
}
const BOARD_SPECS := {
	"ASUS ROG STRIX B650E-F": {"socket":"AM5", "ram":"DDR5", "form":"ATX"},
	"MSI MAG Z790 TOMAHAWK": {"socket":"LGA1700", "ram":"DDR5", "form":"ATX"}
}
const GPU_SPECS := {
	"NVIDIA GeForce RTX 4070 SUPER": {"length":305, "watts":650},
	"NVIDIA GeForce RTX 4080 SUPER": {"length":310, "watts":750},
	"AMD Radeon RX 7900 XTX": {"length":290, "watts":850}
}
const CASE_SPECS := {
	"Lian Li O11 Dynamic EVO": {"gpu_max":426, "form":["ATX","Micro-ATX","Mini-ITX"], "radiator_360":true},
	"NZXT H9 Flow": {"gpu_max":435, "form":["ATX","Micro-ATX","Mini-ITX"], "radiator_360":true},
	"Corsair 5000D Airflow": {"gpu_max":400, "form":["ATX","Micro-ATX","Mini-ITX"], "radiator_360":true}
}
const PSU_SPECS := {
	"Corsair RM850x 850W Gold": {"watts":850},
	"be quiet! Pure Power 12 M 1000W": {"watts":1000}
}

func check(build: Dictionary) -> Array[String]:
	var issues: Array[String] = []
	var cpu_name := str(build.get("CPU", {}).get("name", ""))
	var board_name := str(build.get("Motherboard", {}).get("name", ""))
	var ram_name := str(build.get("RAM", {}).get("name", ""))
	var gpu_name := str(build.get("GPU", {}).get("name", ""))
	var case_name := str(build.get("Case", {}).get("name", ""))
	var psu_name := str(build.get("PSU", {}).get("name", ""))
	var cooler_name := str(build.get("Cooling", {}).get("name", ""))

	var cpu: Dictionary = CPU_SPECS.get(cpu_name, {})
	var board: Dictionary = BOARD_SPECS.get(board_name, {})
	var gpu: Dictionary = GPU_SPECS.get(gpu_name, {})
	var chassis: Dictionary = CASE_SPECS.get(case_name, {})
	var psu: Dictionary = PSU_SPECS.get(psu_name, {})

	if not cpu.is_empty() and not board.is_empty():
		if cpu.socket != board.socket:
			issues.append("CPU SOCKET MISMATCH: %s needs %s, but %s uses %s." % [cpu_name, cpu.socket, board_name, board.socket])
		if cpu.ram != board.ram:
			issues.append("MEMORY PLATFORM MISMATCH: CPU platform expects %s, motherboard supports %s." % [cpu.ram, board.ram])
	if not board.is_empty() and not ram_name.is_empty():
		if not ram_name.contains(str(board.ram)):
			issues.append("RAM TYPE MISMATCH: selected board requires %s memory." % board.ram)
	if not chassis.is_empty() and not board.is_empty():
		if not chassis.form.has(board.form):
			issues.append("CASE FIT: %s does not list support for %s motherboards." % [case_name, board.form])
	if not chassis.is_empty() and not gpu.is_empty():
		if int(gpu.length) > int(chassis.gpu_max):
			issues.append("GPU CLEARANCE: %s is %d mm; case clearance is %d mm." % [gpu_name, gpu.length, chassis.gpu_max])
	if not psu.is_empty() and not gpu.is_empty() and not cpu.is_empty():
		var estimated_load := int(gpu.watts) + int(cpu.tdp) + 150
		var recommended := int(ceil(float(estimated_load) * 1.25 / 50.0) * 50)
		if int(psu.watts) < recommended:
			issues.append("PSU CAPACITY: estimated recommended supply is %d W; selected PSU is %d W." % [recommended, psu.watts])
	if cooler_name.contains("Kraken") and not chassis.is_empty() and not bool(chassis.radiator_360):
		issues.append("COOLER FIT: selected case has no verified 360 mm radiator support.")
	if issues.is_empty():
		issues.append("No conflicts found in the current compatibility rules. Check manufacturer manuals before buying.")
	return issues
