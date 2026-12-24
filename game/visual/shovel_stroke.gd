extends RefCounted
## Physical portion of one hand-shovel stroke in contact with rubble.
## Shared by the blade pose and the recording mixer; travel and return stay quiet.
static func contact(progress: float) -> float:
	return smoothstep(.01,.22,progress)*(1.-smoothstep(.31,.60,progress))
