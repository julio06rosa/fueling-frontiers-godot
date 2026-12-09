extends SceneTree

var jogo
var dados
var erros := 0

func _initialize():
    executar.call_deferred()

func conferir(ok: bool, detalhe: String):
    if not ok:
        erros += 1
        push_error(detalhe)

func preparar(treino := false):
    if current_scene:
        current_scene.free()
    dados.reset_game()
    dados.tutorial_done = not treino
    change_scene_to_file("res://Gameplay.tscn")
    await scene_changed
    jogo = current_scene
    jogo.set_process(false)
    jogo.current_state = jogo.ShipState.WAITING
    jogo.hose_state = jogo.Hose.LATCHED
    jogo.ratio_a = 3
    jogo.ratio_b = 1
    jogo.target_volume = 100

func dosar(porcentagem: float, volume: float):
    jogo.slider_a.value = porcentagem
    if not jogo.is_pump_on:
        jogo.pump_btn.pressed.emit()
    var fator := 0.45 if jogo.fine_flow or jogo.training else 1.0
    jogo._process(volume / (dados.get_flow_rate() * fator))

func executar():
    dados = root.get_node("GameManager")
    await preparar()
    dosar(25, 95)
    jogo.remember_service()
    dados.load_game()
    var gravado: Dictionary = dados.active_service.duplicate(true)
    jogo.restore_service(gravado)
    dosar(75, 5)
    jogo.pump_btn.pressed.emit()
    conferir(is_equal_approx(jogo.delivered_a_percent(), 27.5), "95 UF a 25% + 5 UF a 75%")
    conferir(dados.total_failed == 1 and dados.total_success == 0, "Correção tardia deveria falhar")
    await preparar()
    dosar(75, 100)
    jogo.slider_a.value = 25
    jogo.pump_btn.pressed.emit()
    conferir(dados.total_success == 1, "Ajustar o controle sem fluxo não altera o tanque")
    await preparar()
    dosar(50, 50)
    jogo.toggle_flow()
    dosar(100, 50)
    jogo.pump_btn.pressed.emit()
    conferir(dados.total_success == 1 and is_equal_approx(jogo.delivered_a_percent(),75.0), "Média deve usar volume, mesmo com vazões diferentes")
    await preparar()
    dados.upgrade_auto_valve = true
    dosar(75, 95)
    dosar(75, 12)
    conferir(dados.total_success == 1 and is_equal_approx(jogo.delivered_a_volume,75.0), "Válvula deve limitar ambos os volumes")
    await preparar(true)
    dosar(75, 5)
    dosar(25, 95)
    jogo.slider_a.value = 75
    jogo.pump_btn.pressed.emit()
    conferir(not dados.tutorial_done and jogo.current_volume == 0 and dados.total_failed == 0, "Treino permite repetir mistura incorreta")
    dosar(75, 100)
    jogo.pump_btn.pressed.emit()
    conferir(dados.tutorial_done, "Treino deve terminar após repetir corretamente")
    await preparar(true)
    jogo.flow_button.pressed.emit()
    conferir(jogo.two_dose_training and jogo.mixture_meter.sensor_available, "Ensaio disponível no treino")
    dosar(50, 55)
    conferir(not jogo.is_pump_on and is_equal_approx(jogo.current_volume, 50.0), "Primeira dose deve parar em 50 UF")
    jogo.remember_service()
    dados.load_game()
    jogo.restore_service(dados.active_service)
    jogo.slider_a.value = 100
    jogo._process(0)
    conferir(jogo.two_dose_training and jogo.mixture_meter.inlet_percent == 100 and jogo.mixture_meter.tank_percent == 50, "Ajuste parado preserva a mistura no tanque após retomar")
    dosar(100, 25)
    conferir(is_equal_approx(jogo.mixture_meter.tank_percent, 200.0 / 3.0), "A leitura deve acompanhar a segunda dose")
    dosar(100, 30)
    conferir(jogo.mixture_meter.flow == 0 and not jogo.hose.running and not root.get_node("SoundManager").is_pump_active, "Treino cheio deve cortar o fluxo visual e sonoro")
    conferir(is_equal_approx(jogo.mixture_meter.tank_percent, 75.0), "100 UF com 75% de A no tanque")
    jogo.pump_btn.pressed.emit()
    conferir(dados.tutorial_done, "O ensaio deve ser aceito como treino")
    await preparar()
    jogo.incident = "Filtro com poeira"
    jogo.dust_zones = 7
    jogo.weather_age = 5.0
    dosar(75, 1)
    var som = root.get_node("SoundManager")
    var restrita: float = jogo.mixture_meter.flow
    var tom_restrito: float = som.pump_pitch
    conferir(is_equal_approx(restrita, dados.get_flow_rate() * 0.55), "Filtro obstruído reduz a vazão indicada")
    conferir(not jogo.mixture_meter.sensor_available, "Contrato sem sensor deve ocultar leitura do tanque")
    jogo.open_filter()
    for grade in range(3):
        jogo.maintain("brush", grade)
    jogo.maintain("close", 0)
    dados.upgrade_helper_hud = true
    jogo._process(0.05)
    conferir(jogo.mixture_meter.sensor_available and is_equal_approx(jogo.mixture_meter.flow, dados.get_flow_rate()) and som.pump_pitch > tom_restrito, "Limpeza restaura a vazão e o som do motor")
    jogo.toggle_flow()
    jogo._process(0.05)
    conferir(is_equal_approx(jogo.mixture_meter.flow, dados.get_flow_rate() * 0.45), "Vazão fina reduz leitura e vibração")
    current_scene.free()
    root.get_node("SoundManager").queue_free()
    await create_timer(0.35).timeout
    if erros == 0:
        print("MISTURA_OK")
    quit(1 if erros > 0 else 0)
