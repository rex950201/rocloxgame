--!strict

export type FactionId = "Cultivator" | "Mage"
export type FactionSelection = FactionId | ""
export type ClientRemoteName = "ChooseFaction" | "ToggleMeditate" | "Breakthrough"

export type PlayerData = {
	[string]: unknown,
	Faction: FactionSelection,
	Realm: number,
	XP: number,
	Version: number,
}

export type RealmConfig = {
	Name: string,
	MaxXP: number,
	SuccessRate: number,
}

export type MeditationConfig = {
	BaseXPPerSecond: number,
	OutsideZoneMultiplier: number,
	DefaultZoneMultiplier: number,
	MoveTolerance: number,
}

export type EffectsConfig = {
	MeditationColor: Color3,
	BreakthroughColor: Color3,
	ParticleHighlightColor: Color3,
	ParticleTexture: string,
}

export type GameConfig = {
	Factions: { [FactionId]: string },
	Realms: { RealmConfig },
	Meditation: MeditationConfig,
	Effects: EffectsConfig,
	BreakthroughFailLoss: number,
	RemoteCooldowns: { [ClientRemoteName]: number },
	Validate: () -> (),
}

export type DataServiceAPI = {
	Load: (player: Player) -> PlayerData?,
	Get: (player: Player) -> PlayerData?,
	Save: (player: Player) -> (),
	Release: (player: Player) -> (),
}

export type RateLimiterAPI = {
	Allow: (player: Player, remoteName: ClientRemoteName) -> boolean,
	Forget: (player: Player) -> (),
}

return {}
