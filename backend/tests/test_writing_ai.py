# test_writing_ai.py – Writing Assistant talimat ve doğrulama kurallarının testleri
#
# Yapay zekâ çağrılmaz: sahte (elle yazılmış) cevaplar kullanılır, kredi harcanmaz.
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

import pytest

from app.writing_ai import (
    GRAMMAR_TOPICS,
    MAX_ERRORS,
    RUBRIC_CRITERIA,
    build_prompt,
    clean_errors,
    validate_feedback,
)

TEXT = "Yesterday I go to the market and buyed apples."


def make_error(original, criterion="grammar", topic="past simple"):
    # Testlerde kullanılan sahte bir yapay zekâ hatası
    return {
        "criterion": criterion,
        "topic": topic,
        "original": original,
        "correction": "...",
        "explanation": "...",
        "alternative": None,
    }


def make_scores():
    # 6 ölçütün hepsine geçerli puan veren sahte cevap
    return {key: 3 for key in RUBRIC_CRITERIA}


# --- build_prompt ---

def test_talimat_kullanici_bilgilerini_icerir():
    prompt = build_prompt("B1", ["daily", "business"], ["past simple"], "Write an email.")
    assert "B1" in prompt
    assert "daily, business" in prompt
    assert "past simple" in prompt
    assert "Write an email." in prompt


def test_talimat_rubrik_ve_konu_listesini_icerir():
    prompt = build_prompt("A2", ["general"], [])
    for key in RUBRIC_CRITERIA:
        assert key in prompt
    for topic in GRAMMAR_TOPICS:
        assert topic in prompt


def test_zayif_konu_yoksa_satir_eklenmez():
    prompt = build_prompt("A2", ["general"], [])
    assert "weak topics" not in prompt


def test_serbest_yazida_gorev_puani_istenmez():
    prompt = build_prompt("A2", ["general"], [], task=None)
    assert "free writing" in prompt


# --- clean_errors (README 6.7: uydurmaya karşı) ---

def test_metinde_gecen_hata_kabul_edilir():
    result = clean_errors([make_error("I go")], TEXT)
    assert len(result) == 1
    assert result[0]["topic"] == "past simple"


def test_uydurma_hata_atilir():
    # Kullanıcı "I was swimming" yazmadı
    assert clean_errors([make_error("I was swimming")], TEXT) == []


def test_bos_original_atilir():
    assert clean_errors([make_error(None), make_error("")], TEXT) == []


def test_bilinmeyen_olcut_atilir():
    assert clean_errors([make_error("I go", criterion="style")], TEXT) == []


def test_listede_olmayan_konu_etiketi_silinir_hata_korunur():
    result = clean_errors([make_error("buyed", criterion="mechanics", topic="spelling")], TEXT)
    assert len(result) == 1
    assert result[0]["topic"] is None


def test_en_fazla_max_errors_hata_kalir():
    errors = [make_error("I go") for _ in range(MAX_ERRORS + 5)]
    assert len(clean_errors(errors, TEXT)) == MAX_ERRORS


# --- validate_feedback ve puanlar ---

def test_gecerli_cevap_temizlenerek_doner():
    feedback = {
        "scores": make_scores(),
        "errors": [make_error("I go"), make_error("I was swimming")],
        "summary": "İyi bir başlangıç.",
    }
    result = validate_feedback(feedback, TEXT, has_task=True)
    assert result["scores"] == make_scores()
    assert len(result["errors"]) == 1
    assert result["summary"] == "İyi bir başlangıç."


def test_serbest_yazida_gorev_puani_bos_olur():
    feedback = {"scores": make_scores(), "errors": [], "summary": ""}
    result = validate_feedback(feedback, TEXT, has_task=False)
    assert result["scores"]["task_completion"] is None


@pytest.mark.parametrize("bad_value", ["4", 0, 6, None])
def test_gecersiz_puan_cevabi_reddeder(bad_value):
    scores = make_scores()
    scores["grammar"] = bad_value
    with pytest.raises(ValueError):
        validate_feedback({"scores": scores, "errors": [], "summary": ""}, TEXT, has_task=True)


def test_bos_cevap_reddedilir():
    with pytest.raises(ValueError):
        validate_feedback({}, TEXT, has_task=True)
