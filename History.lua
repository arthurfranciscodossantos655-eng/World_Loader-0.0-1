-- ChangeHistoryService (Ctrl+Z / Ctrl+Y) e trava para operações que alteram o mapa.
local ChangeHistoryService = game:GetService("ChangeHistoryService")

local History = {}

local activeRecording: string? = nil
local busy = false

-- Executa a função dentro de uma gravação. Retorna false se não foi possível gravar.
function History.record(name: string, callback: () -> ()): boolean
	local recording = ChangeHistoryService:TryBeginRecording("WorldLoader: " .. name)
	activeRecording = recording
	if not recording then
		warn("[WorldLoader] Não foi possível iniciar a gravação do histórico; esta ação não entrará no Ctrl+Z.")
	end

	local ok, err = pcall(callback)

	if recording then
		-- Commit mesmo com erro, para que o resultado parcial possa ser desfeito
		ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
		activeRecording = nil
	end
	if not ok then
		error(err, 0)
	end
	return recording ~= nil
end

function History.undo()
	ChangeHistoryService:Undo()
end

function History.redo()
	ChangeHistoryService:Redo()
end

function History.isBusy(): boolean
	return busy
end

-- Roda uma ação por vez. Retorna false se já houver outra em andamento.
function History.exclusive(action: () -> (), onError: (string) -> ()): boolean
	if busy then
		return false
	end
	busy = true
	local ok, err = pcall(action)
	busy = false
	if not ok then
		onError(tostring(err))
	end
	return true
end

-- O Studio não encerra gravações de plugins descarregados; precisamos encerrar aqui.
function History.start(maid)
	maid:Give(function()
		if activeRecording then
			ChangeHistoryService:FinishRecording(activeRecording, Enum.FinishRecordingOperation.Commit)
			activeRecording = nil
		end
		busy = false
	end)
end

return History
