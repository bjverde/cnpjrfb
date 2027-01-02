<?php
class Transforme
{

    public static function getDataGridActionDetalharSocio()
    {
        $actionSocioView = new TDataGridAction(array('SocioViewForm', 'onView'));
        $actionSocioView->setLabel('Detalhar Sócio');
        $actionSocioView->setImage('fa:user green');
        $actionSocioView->setParameter('id', '{id}');
        $actionSocioView->setParameter('cnpj_basico', '{cnpj_basico}');
        $actionSocioView->setParameter('nome_socio_razao_social', '{nome_socio_razao_social}');
        $actionSocioView->setParameter('cpf_cnpj_socio', '{cpf_cnpj_socio}');
        $actionSocioView->setField('cnpj_basico');
        return $actionSocioView;
    }

    /**
     * @param boolean $comEstabelecimento - true quando a grid é de estabelecimentos:
     *                                      abre o estabelecimento da linha, não a matriz
     */
    public static function getDataGridActionDetalharEmpresa($comEstabelecimento = false)
    {
        $action = new TDataGridAction(array('cnpjFormView', 'onView'));
        $action->setLabel("Detalhar Empresa");
        $action->setButtonClass('btn btn-default');
        $action->setImage('fas:building #7C93CF');
        $action->setParameter('cnpj_basico', '{cnpj_basico}');
        if( $comEstabelecimento ){
            $action->setParameter('cnpj_ordem', '{cnpj_ordem}');
            $action->setParameter('cnpj_dv', '{cnpj_dv}');
        }
        $action->setField('cnpj_basico');
        return $action;
    }

    public static function simNao($value)
    {
        if($value === true || $value == 't' || $value === 1 || $value == '1' || $value == 's' || $value == 'S' || $value == 'T'){
            return 'Sim';
        }
        return 'Não';
    }

    public static function numeroBrasil($value)
    {
        if(!$value){
            $value = 0;
        }        
        if (is_string($value)) {
            $value = str_replace(',', '.', $value);
        }
        if(is_numeric($value)){
            return number_format($value, 2, ",", ".");
        }else{
            return $value;
        }
    }

    public static function date($value)
    {
        if( !empty(trim($value)) && $value!='0000-00-00'){
            try{
                $date = new DateTime($value);
                return $date->format('d/m/Y');
            }catch (Exception $e){
                return $value;
            }
        }
    }

    public static function gridDate($value, $object, $row)
    {
        return  self::date($value);
    }

    /**
     * Formata o CNPJ básico (8 caracteres, numérico ou alfanumérico) como XX.XXX.XXX.
     * Caso o valor não tenha 8 caracteres alfanuméricos, devolve o valor original.
     */
    public static function formatCnpjBasico($value)
    {
        if (empty($value)) {
            return $value;
        }
        $limpo = StringHelper::limpaCnpjNovo((string) $value);
        if (strlen($limpo) === 8) {
            return substr($limpo, 0, 2).'.'.substr($limpo, 2, 3).'.'.substr($limpo, 5, 3);
        }
        return $value;
    }

    /**
     * Retorna o campo de entrada padrão para CNPJ básico (numérico ou alfanumérico),
     * com máscara AA.AAA.AAA (unmask = true), maiúsculas e maxLength ajustado para a máscara.
     *
     * @param string $name Nome do campo no formulário
     * @return TEntry
     */
    public static function getCNPJBasico($name = 'cnpj_basico')
    {
        $cnpj_basico = new TEntry($name);
        $cnpj_basico->setMask('AA.AAA.AAA', TRUE);
        $cnpj_basico->forceUpperCase();
        $cnpj_basico->setMaxLength(10); // 8 caracteres + 2 pontos da máscara
        $cnpj_basico->placeholder = "NÚMERO BASE DE INSCRIÇÃO NO CNPJ (OITO PRIMEIROS CARACTERES DO CNPJ).";
        return $cnpj_basico;
    }
}
