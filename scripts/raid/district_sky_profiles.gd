extends RefCounted
## Local copies of the shared night are coloured by district; the hub keeps its own light.
const SKIES := {
	&"tanners_row": {"fog_color":Color("4b5130"),"fog_density":0.016,"ambient_color":Color("8c9060"),"ambient_energy":0.37,"moon_color":Color("bcb277"),"moon_energy":0.70,"moon_pitch":22.0,"moon_yaw":-55.0},
	&"shambles": {"fog_color":Color("482728"),"fog_density":0.014,"ambient_color":Color("987a79"),"ambient_energy":0.58,"moon_color":Color("b48376"),"moon_energy":0.65,"moon_pitch":32.0,"moon_yaw":25.0},
	&"weavers_steps": {"fog_color":Color("304b61"),"fog_density":0.015,"ambient_color":Color("719aa5"),"ambient_energy":0.60,"moon_color":Color("a8cbc9"),"moon_energy":0.65,"moon_pitch":40.0,"moon_yaw":-15.0},
	&"candle_lane": {"fog_color":Color("5b472e"),"fog_density":0.014,"ambient_color":Color("a38d68"),"ambient_energy":0.58,"moon_color":Color("c2a071"),"moon_energy":0.58,"moon_pitch":25.0,"moon_yaw":60.0},
	&"quays": {"fog_color":Color("314e5d"),"fog_density":0.011,"ambient_color":Color("7093a0"),"ambient_energy":0.65,"moon_color":Color("adc5d4"),"moon_energy":0.75,"moon_pitch":28.0,"moon_yaw":-30.0},
	&"saltmarket": {"fog_color":Color("777967"),"fog_density":0.015,"ambient_color":Color("a3aa97"),"ambient_energy":0.60,"moon_color":Color("d4cfad"),"moon_energy":0.70,"moon_pitch":38.0,"moon_yaw":35.0},
	# Terraces: champagne lamplight, clear steel-blue air, silver-green garden shade.
	&"goldsmiths_walk": {"fog_color":Color("62533c"),"fog_density":0.006,"ambient_color":Color("a79d7f"),"ambient_energy":0.62,"moon_color":Color("e0d2a2"),"moon_energy":0.72,"moon_pitch":34.0,"moon_yaw":-65.0},
	&"bourse": {"fog_color":Color("273744"),"fog_density":0.0035,"ambient_color":Color("778897"),"ambient_energy":0.57,"moon_color":Color("bdcfe0"),"moon_energy":0.85,"moon_pitch":46.0,"moon_yaw":80.0},
	&"lindenhall": {"fog_color":Color("30463f"),"fog_density":0.009,"ambient_color":Color("6e9583"),"ambient_energy":0.63,"moon_color":Color("c3dbc3"),"moon_energy":0.80,"moon_pitch":54.0,"moon_yaw":-20.0},
	# Citadel: low smoky torchlight, unpolished slate, then a high cold steel-blue moon.
	&"outer_ward": {"fog_color":Color("46433d"),"fog_density":0.013,"ambient_color":Color("887f75"),"ambient_energy":0.50,"moon_color":Color("a78d78"),"moon_energy":0.42,"moon_pitch":24.0,"moon_yaw":65.0},
	&"treasury": {"fog_color":Color("24282d"),"fog_density":0.008,"ambient_color":Color("70747d"),"ambient_energy":0.46,"moon_color":Color("9faab4"),"moon_energy":0.50,"moon_pitch":30.0,"moon_yaw":115.0},
	&"keep": {"fog_color":Color("1c2831"),"fog_density":0.002,"ambient_color":Color("586a78"),"ambient_energy":0.34,"moon_color":Color("a5becb"),"moon_energy":0.95,"moon_pitch":72.0,"moon_yaw":-35.0},
}
